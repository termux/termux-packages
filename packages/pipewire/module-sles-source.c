/* PipeWire */
/* SPDX-License-Identifier: MIT */
/* Android OpenSL ES source module for PipeWire (Termux) */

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
#include <SLES/OpenSLES_AndroidConfiguration.h>

#include <spa/param/audio/format-utils.h>
#include <spa/param/props.h>
#include <spa/utils/result.h>
#include <spa/utils/string.h>

#include <pipewire/impl.h>
#include <pipewire/pipewire.h>
#include <pipewire/stream.h>

#define NAME "sles-source"

PW_LOG_TOPIC_STATIC(mod_topic, "mod." NAME);
#define PW_LOG_TOPIC_DEFAULT mod_topic

#define DEFAULT_NODE_NAME        "sles_input"
#define DEFAULT_NODE_DESCRIPTION "OpenSL ES Audio Source"
#define DEFAULT_FORMAT           SPA_AUDIO_FORMAT_S16_LE
#define DEFAULT_RATE             48000
#define DEFAULT_CHANNELS         1
#define DEFAULT_NUM_BUFFERS      4
#define DEFAULT_PERIOD_MS        0
#define DEFAULT_PERIOD_FRAMES    1024
#define MAX_BUFFERS              16
#define MIN_BUFFERS              2

static const struct spa_dict_item module_props[] = {
	{ PW_KEY_MODULE_AUTHOR, "Termux <https://termux.dev>" },
	{ PW_KEY_MODULE_DESCRIPTION, "Android OpenSL ES audio source" },
	{ PW_KEY_MODULE_USAGE,
		"( node.name=<name of the source> ) "
		"( node.description=<description of the source> ) "
		"( node.latency=<latency as fraction> ) "
		"( audio.format=<S16LE|S32LE|F32LE> ) "
		"( audio.rate=<sample rate> ) "
		"( audio.channels=<1|2> ) "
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
	size_t read_idx;
	size_t read_off;
	size_t enqueue_idx;
	_Atomic uint32_t ready;
	_Atomic bool running;

	struct spa_source *event_source;

	SLObjectItf engine_obj;
	SLEngineItf engine_itf;
	SLObjectItf recorder_obj;
	SLRecordItf record_itf;
	SLAndroidConfigurationItf config_itf;
	SLAndroidSimpleBufferQueueItf bq_itf;
};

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

	if (bits == 0 || (info->channels != 1 && info->channels != 2))
		return -ENOTSUP;

	*sl = (SLAndroidDataFormat_PCM_EX){ 0 };
	sl->numChannels = info->channels;
	sl->channelMask = (info->channels == 1)
		? SL_SPEAKER_FRONT_CENTER
		: (SL_SPEAKER_FRONT_LEFT | SL_SPEAKER_FRONT_RIGHT);
	sl->sampleRate = info->rate * 1000;
	sl->bitsPerSample = bits;
	sl->containerSize = bits;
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

static void sles_recorder_callback(SLAndroidSimpleBufferQueueItf bq, void *userdata)
{
	struct impl *impl = userdata;
	(void)bq;

	uint32_t r = atomic_load_explicit(&impl->ready, memory_order_relaxed);
	while (r < impl->num_buffers && !atomic_compare_exchange_weak_explicit(
			&impl->ready, &r, r + 1,
			memory_order_release, memory_order_relaxed)) {
	}

	if (atomic_load_explicit(&impl->running, memory_order_acquire) && impl->event_source)
		pw_loop_signal_event(impl->main_loop, impl->event_source);
}

static void sles_destroy(struct impl *impl)
{
	atomic_store_explicit(&impl->running, false, memory_order_release);

	if (impl->record_itf) {
		(*impl->record_itf)->SetRecordState(impl->record_itf, SL_RECORDSTATE_STOPPED);
		impl->record_itf = NULL;
	}
	if (impl->bq_itf) {
		(*impl->bq_itf)->Clear(impl->bq_itf);
		impl->bq_itf = NULL;
	}
	if (impl->recorder_obj) {
		(*impl->recorder_obj)->Destroy(impl->recorder_obj);
		impl->recorder_obj = NULL;
		impl->config_itf = NULL;
	}
	if (impl->engine_obj) {
		(*impl->engine_obj)->Destroy(impl->engine_obj);
		impl->engine_obj = NULL;
		impl->engine_itf = NULL;
	}
	atomic_store_explicit(&impl->ready, 0, memory_order_release);
}

static int sles_init(struct impl *impl)
{
	SLAndroidDataFormat_PCM_EX pcm;
	SLresult res;

	if (spa_info_to_sl_format(&impl->info, &pcm) < 0) {
		pw_log_error("unsupported audio format for OpenSL ES source");
		return -ENOTSUP;
	}

	res = slCreateEngine(&impl->engine_obj, 0, NULL, 0, NULL, NULL);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("slCreateEngine failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->engine_obj)->Realize(impl->engine_obj, SL_BOOLEAN_FALSE);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("engine Realize failed: %d (check RECORD_AUDIO permission)", (int)res);
		goto fail;
	}
	res = (*impl->engine_obj)->GetInterface(impl->engine_obj, SL_IID_ENGINE, &impl->engine_itf);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("GetInterface(SL_IID_ENGINE) failed: %d", (int)res);
		goto fail;
	}

	SLDataLocator_IODevice loc_dev = {
		.locatorType = SL_DATALOCATOR_IODEVICE,
		.deviceType = SL_IODEVICE_AUDIOINPUT,
		.deviceID = SL_DEFAULTDEVICEID_AUDIOINPUT,
		.device = NULL,
	};
	SLDataSource audio_src = {
		.pLocator = &loc_dev,
		.pFormat = NULL,
	};
	SLDataLocator_AndroidSimpleBufferQueue loc_bq = {
		.locatorType = SL_DATALOCATOR_ANDROIDSIMPLEBUFFERQUEUE,
		.numBuffers = impl->num_buffers,
	};
	SLDataSink audio_sink = {
		.pLocator = &loc_bq,
		.pFormat = &pcm,
	};
	const SLInterfaceID ids[2] = {
		SL_IID_ANDROIDSIMPLEBUFFERQUEUE,
		SL_IID_ANDROIDCONFIGURATION,
	};
	const SLboolean req[2] = { SL_BOOLEAN_TRUE, SL_BOOLEAN_FALSE };

	res = (*impl->engine_itf)->CreateAudioRecorder(
			impl->engine_itf, &impl->recorder_obj,
			&audio_src, &audio_sink, 2, ids, req);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("CreateAudioRecorder failed: %d (check RECORD_AUDIO / logcat)", (int)res);
		goto fail;
	}

	res = (*impl->recorder_obj)->GetInterface(
			impl->recorder_obj, SL_IID_ANDROIDCONFIGURATION, &impl->config_itf);
	if (res == SL_RESULT_SUCCESS && impl->config_itf) {
		SLuint32 preset = SL_ANDROID_RECORDING_PRESET_VOICE_RECOGNITION;
		SLresult cfg_res = (*impl->config_itf)->SetConfiguration(
				impl->config_itf, SL_ANDROID_KEY_RECORDING_PRESET,
				&preset, sizeof(preset));
		if (cfg_res != SL_RESULT_SUCCESS)
			pw_log_warn("SetConfiguration(RECORDING_PRESET) failed: %d", (int)cfg_res);
	}

	res = (*impl->recorder_obj)->Realize(impl->recorder_obj, SL_BOOLEAN_FALSE);
	if (res != SL_RESULT_SUCCESS) {
		if (res == SL_RESULT_CONTENT_UNSUPPORTED)
			pw_log_error("AudioRecorder Realize failed: %d (grant Termux RECORD_AUDIO permission)", (int)res);
		else
			pw_log_error("AudioRecorder Realize failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->recorder_obj)->GetInterface(impl->recorder_obj, SL_IID_RECORD, &impl->record_itf);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("GetInterface(SL_IID_RECORD) failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->recorder_obj)->GetInterface(
			impl->recorder_obj, SL_IID_ANDROIDSIMPLEBUFFERQUEUE, &impl->bq_itf);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("GetInterface(SL_IID_ANDROIDSIMPLEBUFFERQUEUE) failed: %d", (int)res);
		goto fail;
	}
	res = (*impl->bq_itf)->RegisterCallback(impl->bq_itf, sles_recorder_callback, impl);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("RegisterCallback failed: %d", (int)res);
		goto fail;
	}

	return 0;

fail:
	sles_destroy(impl);
	return -EIO;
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

	while (atomic_load_explicit(&impl->ready, memory_order_acquire) > 0) {
		struct pw_buffer *b = pw_stream_dequeue_buffer(impl->stream);
		if (!b)
			break;

		struct spa_data *d = &b->buffer->datas[0];
		uint8_t *dst = d->data;
		uint8_t *slot = impl->buf_mem + impl->read_idx * impl->period_bytes;
		size_t avail = impl->period_bytes - impl->read_off;
		size_t copy_bytes = SPA_MIN((size_t)d->maxsize, avail);
		copy_bytes = (copy_bytes / impl->frame_size) * impl->frame_size;

		if (dst && copy_bytes > 0) {
			memcpy(dst, slot + impl->read_off, copy_bytes);
			d->chunk->offset = 0;
			d->chunk->stride = (int32_t)impl->frame_size;
			d->chunk->size = (uint32_t)copy_bytes;
			impl->read_off += copy_bytes;
		} else {
			d->chunk->offset = 0;
			d->chunk->size = 0;
			if (!dst || avail == 0)
				impl->read_off = impl->period_bytes;
		}

		pw_stream_queue_buffer(impl->stream, b);

		if (dst && copy_bytes == 0 && d->maxsize < impl->frame_size)
			break;

		if (impl->read_off >= impl->period_bytes) {
			impl->read_off = 0;
			/* Decrement ready before Enqueue so a fast callback never loses a wakeup count. */
			atomic_fetch_sub_explicit(&impl->ready, 1, memory_order_release);
			SLresult res = (*impl->bq_itf)->Enqueue(
					impl->bq_itf, slot, (SLuint32)impl->period_bytes);
			if (res != SL_RESULT_SUCCESS)
				pw_log_warn("OpenSL ES recorder re-Enqueue failed: %d", (int)res);
			impl->read_idx = (impl->read_idx + 1) % impl->num_buffers;
		}
	}
}

static void sles_start(struct impl *impl)
{
	if (!impl->record_itf || !impl->bq_itf)
		return;
	if (atomic_load_explicit(&impl->running, memory_order_acquire))
		return;

	(*impl->bq_itf)->Clear(impl->bq_itf);
	atomic_store_explicit(&impl->ready, 0, memory_order_release);
	impl->read_idx = 0;
	impl->read_off = 0;
	impl->enqueue_idx = 0;
	atomic_store_explicit(&impl->running, true, memory_order_release);

	for (uint32_t i = 0; i < impl->num_buffers; i++) {
		uint8_t *slot = impl->buf_mem + impl->enqueue_idx * impl->period_bytes;
		SLresult res = (*impl->bq_itf)->Enqueue(impl->bq_itf, slot, (SLuint32)impl->period_bytes);
		if (res != SL_RESULT_SUCCESS)
			pw_log_warn("OpenSL ES recorder Enqueue failed: %d", (int)res);
		impl->enqueue_idx = (impl->enqueue_idx + 1) % impl->num_buffers;
	}

	SLresult res = (*impl->record_itf)->SetRecordState(impl->record_itf, SL_RECORDSTATE_RECORDING);
	if (res != SL_RESULT_SUCCESS) {
		pw_log_error("SetRecordState(RECORDING) failed: %d", (int)res);
		atomic_store_explicit(&impl->running, false, memory_order_release);
		if (impl->stream)
			pw_stream_set_error(impl->stream, -EIO,
					    "OpenSL ES SetRecordState(RECORDING) failed: %d", (int)res);
	}
}

static void sles_stop(struct impl *impl)
{
	if (!atomic_exchange_explicit(&impl->running, false, memory_order_acq_rel))
		return;

	if (impl->record_itf)
		(*impl->record_itf)->SetRecordState(impl->record_itf, SL_RECORDSTATE_STOPPED);
	if (impl->bq_itf)
		(*impl->bq_itf)->Clear(impl->bq_itf);
	atomic_store_explicit(&impl->ready, 0, memory_order_release);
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
				PW_DIRECTION_OUTPUT,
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
		pw_properties_set(impl->stream_props, PW_KEY_MEDIA_CLASS, "Audio/Source");
	if (pw_properties_get(impl->stream_props, PW_KEY_MEDIA_TYPE) == NULL)
		pw_properties_set(impl->stream_props, PW_KEY_MEDIA_TYPE, "Audio");
	if (pw_properties_get(impl->stream_props, PW_KEY_MEDIA_CATEGORY) == NULL)
		pw_properties_set(impl->stream_props, PW_KEY_MEDIA_CATEGORY, "Capture");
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
	if (channels != 1 && channels != 2)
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
	if (channels == 1) {
		impl->info.position[0] = SPA_AUDIO_CHANNEL_MONO;
	} else {
		impl->info.position[0] = SPA_AUDIO_CHANNEL_FL;
		impl->info.position[1] = SPA_AUDIO_CHANNEL_FR;
	}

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
						PW_KEY_CORE_NAME, "pipewire-module-sles-source",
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

	pw_log_info("loaded OpenSL ES source (%u Hz, %u ch, %u x %u ms buffers)",
		    rate, channels, num_buffers, period_ms);
	return 0;

error:
	impl_destroy(impl);
	return res;
}
