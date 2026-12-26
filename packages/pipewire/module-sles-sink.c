/* PipeWire */
/* SPDX-License-Identifier: MIT */
/* Android OpenSL ES sink module for PipeWire (Termux) */

#if defined(__has_include) && __has_include("config.h")
#include "config.h"
#endif

#include <errno.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include <SLES/OpenSLES.h>
#include <SLES/OpenSLES_Android.h>

#include <spa/param/audio/format-utils.h>
#include <spa/param/props.h>
#include <spa/utils/result.h>
#include <spa/utils/string.h>

#include <pipewire/impl.h>
#include <pipewire/pipewire.h>
#include <pipewire/stream.h>

#define NAME "sles-sink"

PW_LOG_TOPIC_STATIC(mod_topic, "mod." NAME);
#define PW_LOG_TOPIC_DEFAULT mod_topic

#define DEFAULT_NODE_NAME        "sles_output"
#define DEFAULT_NODE_DESCRIPTION "OpenSL ES Audio Sink"
#define DEFAULT_FORMAT           SPA_AUDIO_FORMAT_S16_LE
#define DEFAULT_RATE             48000
#define DEFAULT_CHANNELS         2
#define DEFAULT_NUM_BUFFERS      4
#define DEFAULT_PERIOD_MS        0
#define DEFAULT_PERIOD_FRAMES    1024
#define MAX_BUFFERS              16
#define MIN_BUFFERS              2

static const struct spa_dict_item module_props[] = {
	{ PW_KEY_MODULE_AUTHOR, "Termux <https://termux.dev>" },
	{ PW_KEY_MODULE_DESCRIPTION, "Android OpenSL ES audio sink" },
	{ PW_KEY_MODULE_USAGE,
		"( node.name=<name of the sink> ) "
		"( node.description=<description of the sink> ) "
		"( node.latency=<latency as fraction> ) "
		"( audio.format=<S16LE|S32LE|F32LE> ) "
		"( audio.rate=<sample rate> ) "
		"( audio.channels=<number of channels> ) "
		"( audio.position=<channel map> ) "
		"( sles.buffers=<number of buffers, 2..16> ) "
		"( sles.period.ms=<period length in ms> ) "
		"( stream.props=<properties> ) " },
	{ PW_KEY_MODULE_VERSION, PACKAGE_VERSION },
};

struct impl {
	struct pw_context *context;
	struct pw_loop *main_loop;
	struct pw_properties *props;
	struct pw_properties *stream_props;

	struct pw_impl_module *module;
	struct spa_hook module_listener;

	struct pw_core *core;
	struct spa_hook core_listener;
	bool do_disconnect;

	struct pw_stream *stream;
	struct spa_hook stream_listener;

	struct spa_audio_info_raw info;
	size_t frame_size;
	size_t period_frames;
	size_t period_bytes;
	uint32_t num_buffers;
	uint32_t period_ms;

	uint8_t *buf_mem;
	uint8_t *silence_buf;
	size_t write_idx;
	size_t slot_fill;
	uint8_t *pending;
	size_t pending_cap;
	size_t pending_off;
	size_t pending_len;
	_Atomic uint32_t queued;
	_Atomic bool running;
	uint64_t total_enqueued;
	uint64_t underruns;

	struct spa_source *event_source;

	SLObjectItf engine_obj;
	SLEngineItf engine_itf;
	SLObjectItf output_mix_obj;
	SLObjectItf player_obj;
	SLPlayItf play_itf;
	SLBufferQueueItf bq_itf;
};

static SLuint32 guess_channel_mask(uint32_t channels)
{
	switch (channels) {
	case 1:
		return SL_SPEAKER_FRONT_CENTER;
	case 2:
		return SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT;
	case 3:
		return SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT |
			SL_SPEAKER_FRONT_CENTER;
	case 4:
		return SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT |
			SL_SPEAKER_BACK_LEFT | SL_SPEAKER_BACK_RIGHT;
	case 5:
		return SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT |
			SL_SPEAKER_FRONT_CENTER | SL_SPEAKER_BACK_LEFT |
			SL_SPEAKER_BACK_RIGHT;
	case 6:
		return SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT |
			SL_SPEAKER_FRONT_CENTER | SL_SPEAKER_LOW_FREQUENCY |
			SL_SPEAKER_BACK_LEFT | SL_SPEAKER_BACK_RIGHT;
	case 7:
		return SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT |
			SL_SPEAKER_FRONT_CENTER | SL_SPEAKER_LOW_FREQUENCY |
			SL_SPEAKER_BACK_LEFT | SL_SPEAKER_BACK_RIGHT |
			SL_SPEAKER_BACK_CENTER;
	case 8:
		return SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT |
			SL_SPEAKER_FRONT_CENTER | SL_SPEAKER_LOW_FREQUENCY |
			SL_SPEAKER_BACK_LEFT | SL_SPEAKER_BACK_RIGHT |
			SL_SPEAKER_SIDE_LEFT | SL_SPEAKER_SIDE_RIGHT;
	default:
		return 0;
	}
}

static void set_channel_positions(struct spa_audio_info_raw *info, uint32_t channels)
{
	switch (channels) {
	case 1:
		info->position[0] = SPA_AUDIO_CHANNEL_MONO;
		break;
	case 2:
		info->position[0] = SPA_AUDIO_CHANNEL_FL;
		info->position[1] = SPA_AUDIO_CHANNEL_FR;
		break;
	case 3:
		info->position[0] = SPA_AUDIO_CHANNEL_FL;
		info->position[1] = SPA_AUDIO_CHANNEL_FR;
		info->position[2] = SPA_AUDIO_CHANNEL_FC;
		break;
	case 4:
		info->position[0] = SPA_AUDIO_CHANNEL_FL;
		info->position[1] = SPA_AUDIO_CHANNEL_FR;
		info->position[2] = SPA_AUDIO_CHANNEL_RL;
		info->position[3] = SPA_AUDIO_CHANNEL_RR;
		break;
	case 5:
		info->position[0] = SPA_AUDIO_CHANNEL_FL;
		info->position[1] = SPA_AUDIO_CHANNEL_FR;
		info->position[2] = SPA_AUDIO_CHANNEL_FC;
		info->position[3] = SPA_AUDIO_CHANNEL_RL;
		info->position[4] = SPA_AUDIO_CHANNEL_RR;
		break;
	case 6:
		info->position[0] = SPA_AUDIO_CHANNEL_FL;
		info->position[1] = SPA_AUDIO_CHANNEL_FR;
		info->position[2] = SPA_AUDIO_CHANNEL_FC;
		info->position[3] = SPA_AUDIO_CHANNEL_LFE;
		info->position[4] = SPA_AUDIO_CHANNEL_RL;
		info->position[5] = SPA_AUDIO_CHANNEL_RR;
		break;
	case 7:
		info->position[0] = SPA_AUDIO_CHANNEL_FL;
		info->position[1] = SPA_AUDIO_CHANNEL_FR;
		info->position[2] = SPA_AUDIO_CHANNEL_FC;
		info->position[3] = SPA_AUDIO_CHANNEL_LFE;
		info->position[4] = SPA_AUDIO_CHANNEL_RL;
		info->position[5] = SPA_AUDIO_CHANNEL_RR;
		info->position[6] = SPA_AUDIO_CHANNEL_RC;
		break;
	case 8:
		info->position[0] = SPA_AUDIO_CHANNEL_FL;
		info->position[1] = SPA_AUDIO_CHANNEL_FR;
		info->position[2] = SPA_AUDIO_CHANNEL_FC;
		info->position[3] = SPA_AUDIO_CHANNEL_LFE;
		info->position[4] = SPA_AUDIO_CHANNEL_RL;
		info->position[5] = SPA_AUDIO_CHANNEL_RR;
		info->position[6] = SPA_AUDIO_CHANNEL_SL;
		info->position[7] = SPA_AUDIO_CHANNEL_SR;
		break;
	default:
		break;
	}
}

static size_t format_sample_size(enum spa_audio_format fmt)
{
	switch (fmt) {
	case SPA_AUDIO_FORMAT_S16_LE:
		return 2;
	case SPA_AUDIO_FORMAT_S32_LE:
	case SPA_AUDIO_FORMAT_F32_LE:
		return 4;
	default:
		return 0;
	}
}

static enum spa_audio_format parse_format(const char *str)
{
	if (!str || str[0] == '\0')
		return DEFAULT_FORMAT;
	if (spa_streq(str, "S16LE") || spa_streq(str, "S16_LE") || spa_streq(str, "s16le"))
		return SPA_AUDIO_FORMAT_S16_LE;
	if (spa_streq(str, "S32LE") || spa_streq(str, "S32_LE") || spa_streq(str, "s32le"))
		return SPA_AUDIO_FORMAT_S32_LE;
	if (spa_streq(str, "F32LE") || spa_streq(str, "F32_LE") || spa_streq(str, "f32le"))
		return SPA_AUDIO_FORMAT_F32_LE;
	pw_log_warn("unsupported audio.format '%s', falling back to S16LE", str);
	return DEFAULT_FORMAT;
}

static int spa_info_to_sl_format(const struct spa_audio_info_raw *info,
				 SLAndroidDataFormat_PCM_EX *sl)
{
	SLuint32 bits = (SLuint32)format_sample_size(info->format) * 8;
	SLuint32 mask = guess_channel_mask(info->channels);

	if (bits == 0 || mask == 0)
		return -ENOTSUP;

	*sl = (SLAndroidDataFormat_PCM_EX){ 0 };
	sl->numChannels = info->channels;
	sl->sampleRate = info->rate * 1000;
	sl->bitsPerSample = bits;
	sl->containerSize = bits;
	sl->channelMask = mask;
	sl->endianness = SL_BYTEORDER_LITTLEENDIAN;

	if (info->format == SPA_AUDIO_FORMAT_F32_LE) {
		sl->formatType = SL_ANDROID_DATAFORMAT_PCM_EX;
		sl->representation = SL_ANDROID_PCM_REPRESENTATION_FLOAT;
	} else if (bits > 16) {
		sl->formatType = SL_ANDROID_DATAFORMAT_PCM_EX;
		sl->representation = SL_ANDROID_PCM_REPRESENTATION_SIGNED_INT;
	} else {
		sl->formatType = SL_DATAFORMAT_PCM;
		sl->representation = SL_ANDROID_PCM_REPRESENTATION_SIGNED_INT;
	}
	return 0;
}

static void sles_player_callback(SLBufferQueueItf bq, void *userdata)
{
	struct impl *impl = userdata;
	(void)bq;

	uint32_t q = atomic_load_explicit(&impl->queued, memory_order_relaxed);
	while (q > 0 && !atomic_compare_exchange_weak_explicit(
			&impl->queued, &q, q - 1,
			memory_order_release, memory_order_relaxed)) {
	}

	if (atomic_load_explicit(&impl->running, memory_order_acquire) && impl->event_source)
		pw_loop_signal_event(impl->main_loop, impl->event_source);
}

static void sles_destroy(struct impl *impl)
{
	atomic_store_explicit(&impl->running, false, memory_order_release);

	if (impl->play_itf) {
		(*impl->play_itf)->SetPlayState(impl->play_itf, SL_PLAYSTATE_STOPPED);
		impl->play_itf = NULL;
	}
	if (impl->bq_itf) {
		(*impl->bq_itf)->Clear(impl->bq_itf);
		impl->bq_itf = NULL;
	}
	if (impl->player_obj) {
		(*impl->player_obj)->Destroy(impl->player_obj);
		impl->player_obj = NULL;
	}
	if (impl->output_mix_obj) {
		(*impl->output_mix_obj)->Destroy(impl->output_mix_obj);
		impl->output_mix_obj = NULL;
	}
	if (impl->engine_obj) {
		(*impl->engine_obj)->Destroy(impl->engine_obj);
		impl->engine_obj = NULL;
		impl->engine_itf = NULL;
	}
	atomic_store_explicit(&impl->queued, 0, memory_order_release);
}

static int sles_init(struct impl *impl)
{
	SLAndroidDataFormat_PCM_EX pcm;
	SLresult res;

	if (spa_info_to_sl_format(&impl->info, &pcm) < 0) {
		pw_log_error("unsupported audio format for OpenSL ES sink");
		return -ENOTSUP;
	}

	res = slCreateEngine(&impl->engine_obj, 0, NULL, 0, NULL, NULL);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("slCreateEngine failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->engine_obj)->Realize(impl->engine_obj, SL_BOOLEAN_FALSE);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("engine Realize failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->engine_obj)->GetInterface(impl->engine_obj, SL_IID_ENGINE, &impl->engine_itf);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("GetInterface(SL_IID_ENGINE) failed: %d", (int)res);
		goto fail;
	}

	res = (*impl->engine_itf)->CreateOutputMix(impl->engine_itf, &impl->output_mix_obj, 0, NULL, NULL);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("CreateOutputMix failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->output_mix_obj)->Realize(impl->output_mix_obj, SL_BOOLEAN_FALSE);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("OutputMix Realize failed: %d", (int)res);
		goto fail;
	}

	SLDataLocator_BufferQueue loc_bufq = {
		.locatorType = SL_DATALOCATOR_BUFFERQUEUE,
		.numBuffers = impl->num_buffers,
	};
	SLDataSource audio_src = {
		.pLocator = &loc_bufq,
		.pFormat = &pcm,
	};
	SLDataLocator_OutputMix loc_outmix = {
		.locatorType = SL_DATALOCATOR_OUTPUTMIX,
		.outputMix = impl->output_mix_obj,
	};
	SLDataSink audio_sink = {
		.pLocator = &loc_outmix,
		.pFormat = NULL,
	};
	const SLInterfaceID ids[1] = { SL_IID_BUFFERQUEUE };
	const SLboolean req[1] = { SL_BOOLEAN_TRUE };

	res = (*impl->engine_itf)->CreateAudioPlayer(
			impl->engine_itf, &impl->player_obj,
			&audio_src, &audio_sink, 1, ids, req);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("CreateAudioPlayer failed: %d (check logcat for libOpenSLES)", (int)res);
		goto fail;
	}
	res = (*impl->player_obj)->Realize(impl->player_obj, SL_BOOLEAN_FALSE);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("AudioPlayer Realize failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->player_obj)->GetInterface(impl->player_obj, SL_IID_PLAY, &impl->play_itf);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("GetInterface(SL_IID_PLAY) failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->player_obj)->GetInterface(impl->player_obj, SL_IID_BUFFERQUEUE, &impl->bq_itf);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("GetInterface(SL_IID_BUFFERQUEUE) failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->bq_itf)->RegisterCallback(impl->bq_itf, sles_player_callback, impl);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("RegisterCallback failed: %d", (int)res);
		goto fail;
	}

	return 0;

fail:
	sles_destroy(impl);
	return -EIO;
}

static void enqueue_current_slot(struct impl *impl)
{
	uint8_t *slot = impl->buf_mem + impl->write_idx * impl->period_bytes;
	/* Reserve slot before Enqueue so a fast callback never sees queued == 0. */
	atomic_fetch_add_explicit(&impl->queued, 1, memory_order_release);
	SLresult res = (*impl->bq_itf)->Enqueue(impl->bq_itf, slot, (SLuint32)impl->period_bytes);
	if (res == SL_RESULT_SUCCESS) {
		impl->write_idx = (impl->write_idx + 1) % impl->num_buffers;
		impl->total_enqueued++;
	} else {
		uint32_t q = atomic_load_explicit(&impl->queued, memory_order_relaxed);
		while (q > 0 && !atomic_compare_exchange_weak_explicit(
				&impl->queued, &q, q - 1,
				memory_order_release, memory_order_relaxed)) {
		}
		pw_log_warn("OpenSL ES Enqueue failed: %d", (int)res);
	}
	impl->slot_fill = 0;
}

static void enqueue_silence_slot(struct impl *impl)
{
	/* Enqueue dedicated read-only silence buffer so a partial write slot is never clobbered. */
	atomic_fetch_add_explicit(&impl->queued, 1, memory_order_release);
	SLresult res = (*impl->bq_itf)->Enqueue(
			impl->bq_itf, impl->silence_buf, (SLuint32)impl->period_bytes);
	if (res == SL_RESULT_SUCCESS) {
		impl->total_enqueued++;
	} else {
		uint32_t q = atomic_load_explicit(&impl->queued, memory_order_relaxed);
		while (q > 0 && !atomic_compare_exchange_weak_explicit(
				&impl->queued, &q, q - 1,
				memory_order_release, memory_order_relaxed)) {
		}
		pw_log_warn("OpenSL ES silence Enqueue failed: %d", (int)res);
	}
}

static size_t write_pcm_to_slots(struct impl *impl, const uint8_t *src, size_t bytes)
{
	size_t pos = 0;
	while (pos < bytes &&
	       atomic_load_explicit(&impl->queued, memory_order_acquire) < impl->num_buffers) {
		uint8_t *slot = impl->buf_mem + impl->write_idx * impl->period_bytes;
		size_t space = impl->period_bytes - impl->slot_fill;
		size_t copy_bytes = SPA_MIN(bytes - pos, space);

		memcpy(slot + impl->slot_fill, src + pos, copy_bytes);
		impl->slot_fill += copy_bytes;
		pos += copy_bytes;

		if (impl->slot_fill == impl->period_bytes)
			enqueue_current_slot(impl);
	}
	return pos;
}

static void on_event(void *userdata, uint64_t count)
{
	struct impl *impl = userdata;
	(void)count;

	if (!atomic_load_explicit(&impl->running, memory_order_acquire))
		return;

	if (impl->stream && pw_stream_get_state(impl->stream, NULL) == PW_STREAM_STATE_STREAMING) {
		if (pw_stream_is_driving(impl->stream))
			pw_stream_trigger_process(impl->stream);
	}
}

static void on_process(void *userdata)
{
	struct impl *impl = userdata;

	if (!atomic_load_explicit(&impl->running, memory_order_acquire) || !impl->bq_itf)
		return;

	bool got_data = false;

	while (atomic_load_explicit(&impl->queued, memory_order_acquire) < impl->num_buffers) {
		if (impl->pending_len > 0) {
			size_t consumed = write_pcm_to_slots(
					impl, impl->pending + impl->pending_off, impl->pending_len);
			impl->pending_off += consumed;
			impl->pending_len -= consumed;
			if (consumed > 0)
				got_data = true;
			if (impl->pending_len > 0)
				break;
			impl->pending_off = 0;
		}

		struct pw_buffer *b = pw_stream_dequeue_buffer(impl->stream);
		if (!b)
			break;

		struct spa_data *d = &b->buffer->datas[0];
		uint32_t offset = d->chunk->offset;
		uint32_t size = d->chunk->size;
		const uint8_t *data = d->data;

		if (data && size > 0 && offset < d->maxsize) {
			uint32_t avail = SPA_MIN(size, d->maxsize - offset);
			avail = (avail / impl->frame_size) * impl->frame_size;
			if (avail > 0) {
				size_t consumed = write_pcm_to_slots(impl, data + offset, avail);
				size_t rem = avail - consumed;
				got_data = true;
				if (rem > 0) {
					size_t copy_rem = SPA_MIN(rem, impl->pending_cap);
					if (copy_rem < rem)
						pw_log_warn("pending buffer overflow, dropping %zu bytes", rem - copy_rem);
					if (copy_rem > 0) {
						memcpy(impl->pending, data + offset + consumed, copy_rem);
						impl->pending_off = 0;
						impl->pending_len = copy_rem;
					}
				}
			}
		}

		pw_stream_queue_buffer(impl->stream, b);
	}

	uint32_t q = atomic_load_explicit(&impl->queued, memory_order_acquire);
	if (q == 0) {
		/* True underrun: keep OpenSL ES clock alive with silence. */
		impl->underruns++;
		enqueue_silence_slot(impl);
	} else if (q == 1 && impl->slot_fill == 0 && !got_data) {
		/* Headroom exhausted without new data: pad one silence slot. */
		impl->underruns++;
		enqueue_silence_slot(impl);
	}
	if (got_data && impl->slot_fill > 0 &&
	    atomic_load_explicit(&impl->queued, memory_order_acquire) < impl->num_buffers &&
	    impl->event_source && pw_stream_is_driving(impl->stream)) {
		/* Partial slot from a smaller graph quantum (e.g. 256/512 or 44.1/8 kHz):
		 * pull the next graph cycle immediately instead of stalling for a full slot. */
		pw_loop_signal_event(impl->main_loop, impl->event_source);
	}
}

static void sles_start(struct impl *impl)
{
	if (!impl->play_itf || !impl->bq_itf)
		return;
	if (atomic_load_explicit(&impl->running, memory_order_acquire))
		return;

	(*impl->bq_itf)->Clear(impl->bq_itf);
	atomic_store_explicit(&impl->queued, 0, memory_order_release);
	impl->write_idx = 0;
	impl->slot_fill = 0;
	impl->pending_off = 0;
	impl->pending_len = 0;
	impl->total_enqueued = 0;
	impl->underruns = 0;
	atomic_store_explicit(&impl->running, true, memory_order_release);

	SLresult res = (*impl->play_itf)->SetPlayState(impl->play_itf, SL_PLAYSTATE_PLAYING);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("SetPlayState(PLAYING) failed: %d", (int)res);
		atomic_store_explicit(&impl->running, false, memory_order_release);
		if (impl->stream)
			pw_stream_set_error(impl->stream, -EIO,
					    "OpenSL ES SetPlayState(PLAYING) failed: %d", (int)res);
		return;
	}

	/* Prime buffer queue with silence so callbacks start smoothly. */
	uint32_t prime = SPA_MIN(3u, impl->num_buffers - 1);
	for (uint32_t i = 0; i < prime; i++)
		enqueue_silence_slot(impl);
}

static void sles_stop(struct impl *impl)
{
	if (!atomic_exchange_explicit(&impl->running, false, memory_order_acq_rel))
		return;

	if (impl->play_itf)
		(*impl->play_itf)->SetPlayState(impl->play_itf, SL_PLAYSTATE_STOPPED);
	if (impl->bq_itf)
		(*impl->bq_itf)->Clear(impl->bq_itf);
	atomic_store_explicit(&impl->queued, 0, memory_order_release);
	pw_log_info("stopped: enqueued=%llu underruns=%llu",
		    (unsigned long long)impl->total_enqueued,
		    (unsigned long long)impl->underruns);
}

static void on_state_changed(void *userdata, enum pw_stream_state old,
			     enum pw_stream_state state, const char *error)
{
	struct impl *impl = userdata;

	pw_log_info("state changed %s -> %s%s%s",
		    pw_stream_state_as_string(old),
		    pw_stream_state_as_string(state),
		    error ? ": " : "",
		    error ? error : "");

	switch (state) {
	case PW_STREAM_STATE_STREAMING:
		sles_start(impl);
		break;
	case PW_STREAM_STATE_PAUSED:
	case PW_STREAM_STATE_UNCONNECTED:
	case PW_STREAM_STATE_ERROR:
		sles_stop(impl);
		break;
	default:
		break;
	}
}

static const struct pw_stream_events stream_events = {
	PW_VERSION_STREAM_EVENTS,
	.state_changed = on_state_changed,
	.process = on_process,
};

static void core_error(void *data, uint32_t id, int seq, int res, const char *message)
{
	struct impl *impl = data;

	pw_log_error("error id:%u seq:%d res:%d (%s): %s",
		     id, seq, res, spa_strerror(res), message);

	if (id == PW_ID_CORE && res == -EPIPE)
		pw_impl_module_schedule_destroy(impl->module);
}

static const struct pw_core_events core_events = {
	PW_VERSION_CORE_EVENTS,
	.error = core_error,
};

static void impl_destroy(struct impl *impl)
{
	sles_destroy(impl);

	if (impl->event_source) {
		pw_loop_destroy_source(impl->main_loop, impl->event_source);
		impl->event_source = NULL;
	}
	if (impl->stream) {
		spa_hook_remove(&impl->stream_listener);
		pw_stream_destroy(impl->stream);
		impl->stream = NULL;
	}
	if (impl->core && impl->do_disconnect) {
		spa_hook_remove(&impl->core_listener);
		pw_core_disconnect(impl->core);
		impl->core = NULL;
	}
	free(impl->pending);
	free(impl->silence_buf);
	free(impl->buf_mem);
	pw_properties_free(impl->stream_props);
	pw_properties_free(impl->props);
	free(impl);
}

static void module_destroy(void *data)
{
	struct impl *impl = data;
	spa_hook_remove(&impl->module_listener);
	impl_destroy(impl);
}

static const struct pw_impl_module_events module_events = {
	PW_VERSION_IMPL_MODULE_EVENTS,
	.destroy = module_destroy,
};

static int create_stream(struct impl *impl)
{
	uint8_t buffer[1024];
	struct spa_pod_builder b = SPA_POD_BUILDER_INIT(buffer, sizeof(buffer));
	const struct spa_pod *params[1];
	int res;

	const char *node_name = pw_properties_get(impl->stream_props, PW_KEY_NODE_NAME);
	impl->stream = pw_stream_new(impl->core,
				     node_name ? node_name : DEFAULT_NODE_NAME,
				     pw_properties_copy(impl->stream_props));
	if (!impl->stream)
		return -errno;

	pw_stream_add_listener(impl->stream, &impl->stream_listener,
			       &stream_events, impl);

	params[0] = spa_format_audio_raw_build(&b, SPA_PARAM_EnumFormat, &impl->info);

	res = pw_stream_connect(impl->stream,
				PW_DIRECTION_INPUT,
				PW_ID_ANY,
				PW_STREAM_FLAG_MAP_BUFFERS |
				PW_STREAM_FLAG_DRIVER |
				PW_STREAM_FLAG_RT_PROCESS,
				params, 1);
	if (res < 0) {
		pw_log_error("pw_stream_connect failed: %s", spa_strerror(res));
		return res;
	}

	return 0;
}

SPA_EXPORT
int pipewire__module_init(struct pw_impl_module *module, const char *args)
{
	struct pw_context *context = pw_impl_module_get_context(module);
	struct pw_properties *props = NULL;
	struct impl *impl = NULL;
	const char *str;
	uint32_t rate, channels, num_buffers, period_ms;
	enum spa_audio_format format;
	int res;

	PW_LOG_TOPIC_INIT(mod_topic);

	impl = calloc(1, sizeof(struct impl));
	if (!impl)
		return -errno;

	impl->module = module;
	impl->context = context;
	impl->main_loop = pw_context_get_main_loop(context);

	props = args ? pw_properties_new_string(args) : pw_properties_new(NULL, NULL);
	if (!props) {
		res = -errno;
		goto error;
	}
	impl->props = props;

	impl->stream_props = pw_properties_new(NULL, NULL);
	if (!impl->stream_props) {
		res = -errno;
		goto error;
	}
	if ((str = pw_properties_get(props, "stream.props")) != NULL)
		pw_properties_update_string(impl->stream_props, str, strlen(str));

	if (pw_properties_get(impl->stream_props, PW_KEY_MEDIA_CLASS) == NULL)
		pw_properties_set(impl->stream_props, PW_KEY_MEDIA_CLASS, "Audio/Sink");
	if (pw_properties_get(impl->stream_props, PW_KEY_MEDIA_TYPE) == NULL)
		pw_properties_set(impl->stream_props, PW_KEY_MEDIA_TYPE, "Audio");
	if (pw_properties_get(impl->stream_props, PW_KEY_MEDIA_CATEGORY) == NULL)
		pw_properties_set(impl->stream_props, PW_KEY_MEDIA_CATEGORY, "Playback");
	if (pw_properties_get(impl->stream_props, PW_KEY_NODE_NAME) == NULL) {
		const char *nn = pw_properties_get(props, "node.name");
		pw_properties_set(impl->stream_props, PW_KEY_NODE_NAME,
				  nn ? nn : DEFAULT_NODE_NAME);
	}
	if (pw_properties_get(impl->stream_props, PW_KEY_NODE_DESCRIPTION) == NULL) {
		const char *nd = pw_properties_get(props, "node.description");
		pw_properties_set(impl->stream_props, PW_KEY_NODE_DESCRIPTION,
				  nd ? nd : DEFAULT_NODE_DESCRIPTION);
	}
	if ((str = pw_properties_get(props, "node.latency")) != NULL &&
	    pw_properties_get(impl->stream_props, PW_KEY_NODE_LATENCY) == NULL)
		pw_properties_set(impl->stream_props, PW_KEY_NODE_LATENCY, str);

	format = parse_format(pw_properties_get(props, "audio.format"));
	rate = pw_properties_get_uint32(props, "audio.rate", DEFAULT_RATE);
	channels = pw_properties_get_uint32(props, "audio.channels", DEFAULT_CHANNELS);
	num_buffers = pw_properties_get_uint32(props, "sles.buffers", DEFAULT_NUM_BUFFERS);
	period_ms = pw_properties_get_uint32(props, "sles.period.ms", DEFAULT_PERIOD_MS);

	if (rate < 8000 || rate > 192000)
		rate = DEFAULT_RATE;
	if (channels < 1 || channels > 8)
		channels = DEFAULT_CHANNELS;
	if (num_buffers < MIN_BUFFERS)
		num_buffers = MIN_BUFFERS;
	if (num_buffers > MAX_BUFFERS)
		num_buffers = MAX_BUFFERS;
	if (period_ms > 0) {
		if (period_ms < 5)
			period_ms = 5;
		if (period_ms > 250)
			period_ms = 250;
		impl->period_frames = ((size_t)rate * period_ms) / 1000;
	} else {
		/* Match PipeWire's default 1024-frame quantum at 48 kHz, and stay ~21 ms at low/high rates. */
		if (rate == DEFAULT_RATE)
			impl->period_frames = DEFAULT_PERIOD_FRAMES;
		else
			impl->period_frames = ((size_t)rate * DEFAULT_PERIOD_FRAMES) / DEFAULT_RATE;
		period_ms = (uint32_t)((impl->period_frames * 1000) / rate);
	}

	impl->info = SPA_AUDIO_INFO_RAW_INIT(
		.format = format,
		.rate = rate,
		.channels = channels,
	);
	set_channel_positions(&impl->info, channels);

	impl->frame_size = format_sample_size(format) * channels;
	impl->num_buffers = num_buffers;
	impl->period_ms = period_ms;
	if (impl->period_frames == 0)
		impl->period_frames = 256;
	impl->period_bytes = impl->period_frames * impl->frame_size;

	if (pw_properties_get(impl->stream_props, PW_KEY_NODE_LATENCY) == NULL)
		pw_properties_setf(impl->stream_props, PW_KEY_NODE_LATENCY,
				   "%zu/%u", impl->period_frames, rate);

	impl->buf_mem = calloc(impl->num_buffers, impl->period_bytes);
	if (!impl->buf_mem) {
		res = -errno;
		goto error;
	}

	impl->silence_buf = calloc(1, impl->period_bytes);
	if (!impl->silence_buf) {
		res = -errno;
		goto error;
	}

	/* Pre-allocate staging buffer so on_process() never calls malloc/realloc on the RT thread. */
	impl->pending_cap = SPA_MAX(impl->period_bytes * 4, (size_t)8192 * impl->frame_size);
	impl->pending = calloc(1, impl->pending_cap);
	if (!impl->pending) {
		res = -errno;
		goto error;
	}

	impl->event_source = pw_loop_add_event(impl->main_loop, on_event, impl);
	if (!impl->event_source) {
		res = -errno;
		pw_log_error("pw_loop_add_event failed: %s", spa_strerror(res));
		goto error;
	}

	if ((res = sles_init(impl)) < 0)
		goto error;

	impl->core = pw_context_connect(impl->context,
					pw_properties_new(
						PW_KEY_CORE_NAME, "pipewire-module-sles-sink",
						NULL),
					0);
	if (!impl->core) {
		res = -errno;
		pw_log_error("pw_context_connect failed: %s", spa_strerror(res));
		goto error;
	}
	impl->do_disconnect = true;
	pw_core_add_listener(impl->core, &impl->core_listener, &core_events, impl);

	if ((res = create_stream(impl)) < 0)
		goto error;

	pw_impl_module_add_listener(module, &impl->module_listener, &module_events, impl);
	pw_impl_module_update_properties(module, &SPA_DICT_INIT_ARRAY(module_props));

	pw_log_info("loaded OpenSL ES sink (%u Hz, %u ch, %u x %u ms buffers)",
		    rate, channels, num_buffers, period_ms);
	return 0;

error:
	impl_destroy(impl);
	return res;
}
