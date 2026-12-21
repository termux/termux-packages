/* PipeWire */
/* SPDX-License-Identifier: MIT */
/* Android AAudio sink module for PipeWire (Termux) */

#if defined(__has_include) && __has_include("config.h")
#include "config.h"
#endif

#include <dlfcn.h>
#include <errno.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include <android/versioning.h>
#undef __INTRODUCED_IN
#define __INTRODUCED_IN(api_level)
#include <aaudio/AAudio.h>

#include <spa/param/audio/format-utils.h>
#include <spa/param/props.h>
#include <spa/utils/result.h>
#include <spa/utils/string.h>

#include <pipewire/impl.h>
#include <pipewire/pipewire.h>
#include <pipewire/stream.h>

#define NAME "aaudio-sink"

PW_LOG_TOPIC_STATIC(mod_topic, "mod." NAME);
#define PW_LOG_TOPIC_DEFAULT mod_topic

#define DEFAULT_NODE_NAME        "aaudio_output"
#define DEFAULT_NODE_DESCRIPTION "AAudio Audio Sink"
#define DEFAULT_FORMAT           SPA_AUDIO_FORMAT_S16_LE
#define DEFAULT_RATE             48000
#define DEFAULT_CHANNELS         2
#define DEFAULT_PERIOD_FRAMES    1024
#define DEFAULT_PERF_MODE        AAUDIO_PERFORMANCE_MODE_LOW_LATENCY

static const struct spa_dict_item module_props[] = {
	{ PW_KEY_MODULE_AUTHOR, "Termux <https://termux.dev>" },
	{ PW_KEY_MODULE_DESCRIPTION, "Android AAudio audio sink" },
	{ PW_KEY_MODULE_USAGE,
		"( node.name=<name of the sink> ) "
		"( node.description=<description of the sink> ) "
		"( node.latency=<latency as fraction> ) "
		"( audio.format=<S16LE|F32LE> ) "
		"( audio.rate=<sample rate> ) "
		"( audio.channels=<number of channels> ) "
		"( audio.position=<channel map> ) "
		"( aaudio.performance.mode=<none|low-latency|power-saving> ) "
		"( aaudio.buffer.frames=<buffer size in frames, 0=auto> ) "
		"( aaudio.no.close=<true|false, avoid AAudioStream_close segfaults> ) "
		"( stream.props=<properties> ) " },
	{ PW_KEY_MODULE_VERSION, PACKAGE_VERSION },
};

/* Dynamically loaded libaaudio.so symbols (avoids linking API 26+ libs at build time). */
struct aaudio_api {
	void *handle;
	aaudio_result_t (*createStreamBuilder)(AAudioStreamBuilder **builder);
	aaudio_result_t (*builder_delete)(AAudioStreamBuilder *builder);
	void (*builder_setDirection)(AAudioStreamBuilder *builder, aaudio_direction_t direction);
	void (*builder_setSharingMode)(AAudioStreamBuilder *builder, aaudio_sharing_mode_t sharingMode);
	void (*builder_setPerformanceMode)(AAudioStreamBuilder *builder, aaudio_performance_mode_t mode);
	void (*builder_setFormat)(AAudioStreamBuilder *builder, aaudio_format_t format);
	void (*builder_setSampleRate)(AAudioStreamBuilder *builder, int32_t sampleRate);
	void (*builder_setChannelCount)(AAudioStreamBuilder *builder, int32_t channelCount);
	void (*builder_setDataCallback)(AAudioStreamBuilder *builder, AAudioStream_dataCallback cb, void *userData);
	void (*builder_setErrorCallback)(AAudioStreamBuilder *builder, AAudioStream_errorCallback cb, void *userData);
	aaudio_result_t (*builder_openStream)(AAudioStreamBuilder *builder, AAudioStream **stream);
	aaudio_result_t (*stream_requestStart)(AAudioStream *stream);
	aaudio_result_t (*stream_requestStop)(AAudioStream *stream);
	aaudio_result_t (*stream_close)(AAudioStream *stream);
	aaudio_result_t (*stream_waitForStateChange)(AAudioStream *stream, aaudio_stream_state_t inputState, aaudio_stream_state_t *nextState, int64_t timeoutNanoseconds);
	int32_t (*stream_getSampleRate)(AAudioStream *stream);
	int32_t (*stream_getChannelCount)(AAudioStream *stream);
	int32_t (*stream_getFramesPerBurst)(AAudioStream *stream);
	int32_t (*stream_getBufferSizeInFrames)(AAudioStream *stream);
	int32_t (*stream_setBufferSizeInFrames)(AAudioStream *stream, int32_t numFrames);
	int32_t (*stream_getBufferCapacityInFrames)(AAudioStream *stream);
	aaudio_format_t (*stream_getFormat)(AAudioStream *stream);
	int32_t (*stream_getXRunCount)(AAudioStream *stream);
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
	aaudio_performance_mode_t perf_mode;
	int32_t req_buffer_frames;
	bool no_close;

	/* Lock-free SPSC byte ring buffer (power-of-two capacity). */
	uint8_t *ring_buf;
	size_t ring_cap;
	size_t ring_mask;
	_Atomic size_t read_pos;
	_Atomic size_t write_pos;

	/* Pre-allocated staging buffer so on_process() never drops partial buffers. */
	uint8_t *pending;
	size_t pending_cap;
	size_t pending_off;
	size_t pending_len;

	_Atomic bool running;
	_Atomic bool need_reopen;
	_Atomic uint64_t total_frames;
	_Atomic uint64_t underruns;
	_Atomic uint64_t callbacks;
	_Atomic uint32_t reopen_count;

	struct spa_source *event_source;

	struct aaudio_api api;
	AAudioStream *aa_stream;
};

static size_t next_pow2(size_t n)
{
	size_t p = 1;
	while (p < n)
		p <<= 1;
	return p;
}

static void set_channel_positions(struct spa_audio_info_raw *info, uint32_t channels)
{
	static const enum spa_audio_channel pos1[] = { SPA_AUDIO_CHANNEL_MONO };
	static const enum spa_audio_channel pos2[] = {
		SPA_AUDIO_CHANNEL_FL, SPA_AUDIO_CHANNEL_FR,
	};
	static const enum spa_audio_channel pos3[] = {
		SPA_AUDIO_CHANNEL_FL, SPA_AUDIO_CHANNEL_FR, SPA_AUDIO_CHANNEL_FC,
	};
	static const enum spa_audio_channel pos4[] = {
		SPA_AUDIO_CHANNEL_FL, SPA_AUDIO_CHANNEL_FR,
		SPA_AUDIO_CHANNEL_RL, SPA_AUDIO_CHANNEL_RR,
	};
	static const enum spa_audio_channel pos5[] = {
		SPA_AUDIO_CHANNEL_FL, SPA_AUDIO_CHANNEL_FR,
		SPA_AUDIO_CHANNEL_RL, SPA_AUDIO_CHANNEL_RR,
		SPA_AUDIO_CHANNEL_FC,
	};
	static const enum spa_audio_channel pos6[] = {
		SPA_AUDIO_CHANNEL_FL, SPA_AUDIO_CHANNEL_FR, SPA_AUDIO_CHANNEL_FC,
		SPA_AUDIO_CHANNEL_LFE, SPA_AUDIO_CHANNEL_RL, SPA_AUDIO_CHANNEL_RR,
	};
	static const enum spa_audio_channel pos7[] = {
		SPA_AUDIO_CHANNEL_FL, SPA_AUDIO_CHANNEL_FR, SPA_AUDIO_CHANNEL_FC,
		SPA_AUDIO_CHANNEL_LFE, SPA_AUDIO_CHANNEL_RL, SPA_AUDIO_CHANNEL_RR,
		SPA_AUDIO_CHANNEL_RC,
	};
	static const enum spa_audio_channel pos8[] = {
		SPA_AUDIO_CHANNEL_FL, SPA_AUDIO_CHANNEL_FR, SPA_AUDIO_CHANNEL_FC,
		SPA_AUDIO_CHANNEL_LFE, SPA_AUDIO_CHANNEL_RL, SPA_AUDIO_CHANNEL_RR,
		SPA_AUDIO_CHANNEL_SL, SPA_AUDIO_CHANNEL_SR,
	};
	const enum spa_audio_channel *pos = NULL;

	switch (channels) {
	case 1: pos = pos1; break;
	case 2: pos = pos2; break;
	case 3: pos = pos3; break;
	case 4: pos = pos4; break;
	case 5: pos = pos5; break;
	case 6: pos = pos6; break;
	case 7: pos = pos7; break;
	case 8: pos = pos8; break;
	default: return;
	}
	for (uint32_t i = 0; i < channels; i++)
		info->position[i] = pos[i];
}

static size_t format_sample_size(enum spa_audio_format fmt)
{
	switch (fmt) {
	case SPA_AUDIO_FORMAT_S16_LE:
		return 2;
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
	if (spa_streq(str, "F32LE") || spa_streq(str, "F32_LE") || spa_streq(str, "f32le"))
		return SPA_AUDIO_FORMAT_F32_LE;
	pw_log_warn("unsupported audio.format '%s', falling back to S16LE", str);
	return DEFAULT_FORMAT;
}

static aaudio_performance_mode_t parse_perf_mode(const char *str)
{
	if (!str || str[0] == '\0')
		return DEFAULT_PERF_MODE;
	if (spa_streq(str, "none") || spa_streq(str, "NONE") || spa_streq(str, "0"))
		return AAUDIO_PERFORMANCE_MODE_NONE;
	if (spa_streq(str, "power-saving") || spa_streq(str, "POWER_SAVING") || spa_streq(str, "11"))
		return AAUDIO_PERFORMANCE_MODE_POWER_SAVING;
	if (spa_streq(str, "low-latency") || spa_streq(str, "LOW_LATENCY") || spa_streq(str, "12"))
		return AAUDIO_PERFORMANCE_MODE_LOW_LATENCY;
	pw_log_warn("unknown aaudio.performance.mode '%s', using low-latency", str);
	return DEFAULT_PERF_MODE;
}

static void aaudio_unload(struct aaudio_api *api)
{
	if (api->handle) {
		dlclose(api->handle);
		api->handle = NULL;
	}
	memset(api, 0, sizeof(*api));
}

static int aaudio_load(struct aaudio_api *api)
{
	memset(api, 0, sizeof(*api));
	api->handle = dlopen("libaaudio.so", RTLD_LAZY | RTLD_LOCAL);
	if (!api->handle) {
		pw_log_info("libaaudio.so unavailable (%s); AAudio sink requires Android 8+ (API 26+)",
			    dlerror());
		return -ENOTSUP;
	}

#define LOAD_SYM(field, sym) do { \
	api->field = dlsym(api->handle, sym); \
	if (!api->field) { \
		pw_log_error("dlsym(%s) failed: %s", sym, dlerror()); \
		aaudio_unload(api); \
		return -ENOTSUP; \
	} \
} while (0)

	LOAD_SYM(createStreamBuilder, "AAudio_createStreamBuilder");
	LOAD_SYM(builder_delete, "AAudioStreamBuilder_delete");
	LOAD_SYM(builder_setDirection, "AAudioStreamBuilder_setDirection");
	LOAD_SYM(builder_setSharingMode, "AAudioStreamBuilder_setSharingMode");
	LOAD_SYM(builder_setPerformanceMode, "AAudioStreamBuilder_setPerformanceMode");
	LOAD_SYM(builder_setFormat, "AAudioStreamBuilder_setFormat");
	LOAD_SYM(builder_setSampleRate, "AAudioStreamBuilder_setSampleRate");
	LOAD_SYM(builder_setChannelCount, "AAudioStreamBuilder_setChannelCount");
	LOAD_SYM(builder_setDataCallback, "AAudioStreamBuilder_setDataCallback");
	LOAD_SYM(builder_setErrorCallback, "AAudioStreamBuilder_setErrorCallback");
	LOAD_SYM(builder_openStream, "AAudioStreamBuilder_openStream");
	LOAD_SYM(stream_requestStart, "AAudioStream_requestStart");
	LOAD_SYM(stream_requestStop, "AAudioStream_requestStop");
	LOAD_SYM(stream_close, "AAudioStream_close");
	api->stream_waitForStateChange = dlsym(api->handle, "AAudioStream_waitForStateChange");
	LOAD_SYM(stream_getSampleRate, "AAudioStream_getSampleRate");
	LOAD_SYM(stream_getChannelCount, "AAudioStream_getChannelCount");
	LOAD_SYM(stream_getFramesPerBurst, "AAudioStream_getFramesPerBurst");
	LOAD_SYM(stream_getBufferSizeInFrames, "AAudioStream_getBufferSizeInFrames");
	LOAD_SYM(stream_setBufferSizeInFrames, "AAudioStream_setBufferSizeInFrames");
	LOAD_SYM(stream_getBufferCapacityInFrames, "AAudioStream_getBufferCapacityInFrames");
	LOAD_SYM(stream_getFormat, "AAudioStream_getFormat");
	LOAD_SYM(stream_getXRunCount, "AAudioStream_getXRunCount");

#undef LOAD_SYM
	return 0;
}

static size_t ring_avail_read(const struct impl *impl)
{
	size_t w = atomic_load_explicit(&impl->write_pos, memory_order_acquire);
	size_t r = atomic_load_explicit(&impl->read_pos, memory_order_relaxed);
	return w - r;
}

static size_t ring_avail_write(const struct impl *impl)
{
	size_t w = atomic_load_explicit(&impl->write_pos, memory_order_relaxed);
	size_t r = atomic_load_explicit(&impl->read_pos, memory_order_acquire);
	return impl->ring_cap - (w - r);
}

static size_t ring_write(struct impl *impl, const uint8_t *src, size_t n)
{
	size_t avail = ring_avail_write(impl);
	if (n > avail)
		n = avail;
	if (n == 0)
		return 0;

	size_t w = atomic_load_explicit(&impl->write_pos, memory_order_relaxed);
	size_t off = w & impl->ring_mask;
	size_t first = SPA_MIN(n, impl->ring_cap - off);

	memcpy(impl->ring_buf + off, src, first);
	if (n > first)
		memcpy(impl->ring_buf, src + first, n - first);

	atomic_store_explicit(&impl->write_pos, w + n, memory_order_release);
	return n;
}

static size_t ring_read(struct impl *impl, uint8_t *dst, size_t n)
{
	size_t avail = ring_avail_read(impl);
	if (n > avail)
		n = avail;
	if (n == 0)
		return 0;

	size_t r = atomic_load_explicit(&impl->read_pos, memory_order_relaxed);
	size_t off = r & impl->ring_mask;
	size_t first = SPA_MIN(n, impl->ring_cap - off);

	memcpy(dst, impl->ring_buf + off, first);
	if (n > first)
		memcpy(dst + first, impl->ring_buf, n - first);

	atomic_store_explicit(&impl->read_pos, r + n, memory_order_release);
	return n;
}

static aaudio_data_callback_result_t aaudio_data_cb(AAudioStream *stream,
						    void *userdata,
						    void *audio_data,
						    int32_t num_frames)
{
	struct impl *impl = userdata;
	(void)stream;

	if (!atomic_load_explicit(&impl->running, memory_order_acquire)) {
		if (num_frames > 0)
			memset(audio_data, 0, (size_t)num_frames * impl->frame_size);
		return AAUDIO_CALLBACK_RESULT_STOP;
	}
	if (num_frames <= 0)
		return AAUDIO_CALLBACK_RESULT_CONTINUE;

	size_t req_bytes = (size_t)num_frames * impl->frame_size;
	size_t got = ring_read(impl, audio_data, req_bytes);
	if (got < req_bytes) {
		memset((uint8_t *)audio_data + got, 0, req_bytes - got);
		atomic_fetch_add_explicit(&impl->underruns, 1, memory_order_relaxed);
	}

	atomic_fetch_add_explicit(&impl->total_frames, (uint64_t)num_frames, memory_order_relaxed);
	atomic_fetch_add_explicit(&impl->callbacks, 1, memory_order_relaxed);

	if (impl->event_source && ring_avail_read(impl) < (impl->ring_cap / 2))
		pw_loop_signal_event(impl->main_loop, impl->event_source);

	return AAUDIO_CALLBACK_RESULT_CONTINUE;
}

static void aaudio_error_cb(AAudioStream *stream, void *userdata, aaudio_result_t error)
{
	struct impl *impl = userdata;
	(void)stream;

	if (error == AAUDIO_ERROR_DISCONNECTED)
		pw_log_warn("AAudio stream disconnected (route change?); scheduling reopen");
	else
		pw_log_warn("AAudio error %d; scheduling reopen", (int)error);

	atomic_store_explicit(&impl->running, false, memory_order_release);
	atomic_store_explicit(&impl->need_reopen, true, memory_order_release);
	if (impl->event_source)
		pw_loop_signal_event(impl->main_loop, impl->event_source);
}

static void aaudio_close_stream(struct impl *impl)
{
	if (!impl->aa_stream)
		return;

	impl->api.stream_requestStop(impl->aa_stream);
	if (impl->api.stream_waitForStateChange) {
		aaudio_stream_state_t next = AAUDIO_STREAM_STATE_UNKNOWN;
		/* Wait up to 200 ms for the callback thread to stop before freeing ring_buf. */
		impl->api.stream_waitForStateChange(impl->aa_stream,
						    AAUDIO_STREAM_STATE_STOPPING,
						    &next, 200000000LL);
	}
	if (!impl->no_close)
		impl->api.stream_close(impl->aa_stream);
	impl->aa_stream = NULL;
}

static int aaudio_open_stream(struct impl *impl)
{
	AAudioStreamBuilder *builder = NULL;
	AAudioStream *stream = NULL;
	aaudio_result_t res;
	aaudio_format_t aa_fmt = (impl->info.format == SPA_AUDIO_FORMAT_F32_LE)
		? AAUDIO_FORMAT_PCM_FLOAT
		: AAUDIO_FORMAT_PCM_I16;

	res = impl->api.createStreamBuilder(&builder);
	if (res != AAUDIO_OK || !builder) {
		pw_log_error("AAudio_createStreamBuilder failed: %d", (int)res);
		return -EIO;
	}

	impl->api.builder_setDirection(builder, AAUDIO_DIRECTION_OUTPUT);
	impl->api.builder_setSharingMode(builder, AAUDIO_SHARING_MODE_SHARED);
	impl->api.builder_setPerformanceMode(builder, impl->perf_mode);
	impl->api.builder_setFormat(builder, aa_fmt);
	impl->api.builder_setSampleRate(builder, (int32_t)impl->info.rate);
	impl->api.builder_setChannelCount(builder, (int32_t)impl->info.channels);
	impl->api.builder_setDataCallback(builder, aaudio_data_cb, impl);
	impl->api.builder_setErrorCallback(builder, aaudio_error_cb, impl);

	res = impl->api.builder_openStream(builder, &stream);
	impl->api.builder_delete(builder);

	if (res != AAUDIO_OK || !stream) {
		pw_log_error("AAudioStreamBuilder_openStream failed: %d", (int)res);
		return -EIO;
	}

	int32_t actual_rate = impl->api.stream_getSampleRate(stream);
	int32_t actual_ch = impl->api.stream_getChannelCount(stream);
	aaudio_format_t actual_fmt = impl->api.stream_getFormat(stream);
	int32_t burst = impl->api.stream_getFramesPerBurst(stream);
	int32_t cap = impl->api.stream_getBufferCapacityInFrames(stream);

	if (actual_rate != (int32_t)impl->info.rate ||
	    actual_ch != (int32_t)impl->info.channels ||
	    actual_fmt != aa_fmt) {
		if (impl->stream) {
			pw_log_error("AAudio reopened with mismatched format (%d Hz, %d ch, fmt=%d; expected %u Hz, %u ch, fmt=%d)",
				     actual_rate, actual_ch, (int)actual_fmt,
				     impl->info.rate, impl->info.channels, (int)aa_fmt);
			if (!impl->no_close)
				impl->api.stream_close(stream);
			return -EIO;
		}
		pw_log_warn("AAudio negotiated %d Hz, %d ch, fmt=%d (requested %u Hz, %u ch, fmt=%d)",
			    actual_rate, actual_ch, (int)actual_fmt,
			    impl->info.rate, impl->info.channels, (int)aa_fmt);
		if (actual_rate >= 8000 && actual_rate <= 192000)
			impl->info.rate = (uint32_t)actual_rate;
		if (actual_ch >= 1 && actual_ch <= 8) {
			impl->info.channels = (uint32_t)actual_ch;
			set_channel_positions(&impl->info, impl->info.channels);
		}
		if (actual_fmt == AAUDIO_FORMAT_PCM_FLOAT)
			impl->info.format = SPA_AUDIO_FORMAT_F32_LE;
		else if (actual_fmt == AAUDIO_FORMAT_PCM_I16)
			impl->info.format = SPA_AUDIO_FORMAT_S16_LE;
		else {
			pw_log_error("AAudio negotiated unsupported PCM format %d", (int)actual_fmt);
			if (!impl->no_close)
				impl->api.stream_close(stream);
			return -ENOTSUP;
		}
		impl->frame_size = format_sample_size(impl->info.format) * impl->info.channels;
	}

	int32_t target_frames = impl->req_buffer_frames;
	if (target_frames <= 0 && burst > 0)
		target_frames = burst * 3;
	if (target_frames > 0 && cap > 0) {
		if (target_frames > cap)
			target_frames = cap;
		impl->api.stream_setBufferSizeInFrames(stream, target_frames);
	}

	pw_log_info("opened AAudio stream (%d Hz, %d ch, fmt=%d, burst=%d, buf=%d/%d frames)",
		    actual_rate, actual_ch, (int)actual_fmt, burst,
		    impl->api.stream_getBufferSizeInFrames(stream), cap);

	impl->aa_stream = stream;
	return 0;
}

static void aaudio_start(struct impl *impl)
{
	if (!impl->aa_stream) {
		if (aaudio_open_stream(impl) < 0) {
			if (impl->stream)
				pw_stream_set_error(impl->stream, -EIO,
						    "failed to open AAudio stream");
			return;
		}
	}
	if (atomic_load_explicit(&impl->running, memory_order_acquire))
		return;

	atomic_store_explicit(&impl->read_pos, 0, memory_order_relaxed);
	atomic_store_explicit(&impl->write_pos, 0, memory_order_release);
	impl->pending_off = 0;
	impl->pending_len = 0;
	atomic_store_explicit(&impl->total_frames, 0, memory_order_relaxed);
	atomic_store_explicit(&impl->underruns, 0, memory_order_relaxed);
	atomic_store_explicit(&impl->callbacks, 0, memory_order_relaxed);
	atomic_store_explicit(&impl->need_reopen, false, memory_order_release);
	atomic_store_explicit(&impl->running, true, memory_order_release);

	aaudio_result_t res = impl->api.stream_requestStart(impl->aa_stream);
	if (res != AAUDIO_OK) {
		pw_log_error("AAudioStream_requestStart failed: %d", (int)res);
		atomic_store_explicit(&impl->running, false, memory_order_release);
		if (impl->stream)
			pw_stream_set_error(impl->stream, -EIO,
					    "AAudioStream_requestStart failed: %d", (int)res);
	}
}

static void aaudio_stop(struct impl *impl)
{
	bool was_running = atomic_exchange_explicit(&impl->running, false, memory_order_acq_rel);
	if (!was_running)
		return;

	int32_t xruns = impl->aa_stream ? impl->api.stream_getXRunCount(impl->aa_stream) : 0;
	if (impl->aa_stream)
		impl->api.stream_requestStop(impl->aa_stream);

	pw_log_info("stopped: frames=%llu callbacks=%llu underruns=%llu xruns=%d reopens=%u",
		    (unsigned long long)atomic_load_explicit(&impl->total_frames, memory_order_relaxed),
		    (unsigned long long)atomic_load_explicit(&impl->callbacks, memory_order_relaxed),
		    (unsigned long long)atomic_load_explicit(&impl->underruns, memory_order_relaxed),
		    xruns,
		    atomic_load_explicit(&impl->reopen_count, memory_order_relaxed));
}

static void on_event(void *userdata, uint64_t count)
{
	struct impl *impl = userdata;
	(void)count;

	if (atomic_exchange_explicit(&impl->need_reopen, false, memory_order_acq_rel)) {
		uint32_t n = atomic_fetch_add_explicit(&impl->reopen_count, 1, memory_order_relaxed) + 1;
		pw_log_info("reopening AAudio stream (attempt %u)", n);
		aaudio_close_stream(impl);
		if (impl->stream &&
		    pw_stream_get_state(impl->stream, NULL) == PW_STREAM_STATE_STREAMING) {
			if (aaudio_open_stream(impl) == 0)
				aaudio_start(impl);
			else
				pw_stream_set_error(impl->stream, -EIO,
						    "failed to reopen AAudio stream");
		}
		return;
	}

	if (!atomic_load_explicit(&impl->running, memory_order_acquire))
		return;

	if (impl->stream &&
	    pw_stream_get_state(impl->stream, NULL) == PW_STREAM_STATE_STREAMING &&
	    pw_stream_is_driving(impl->stream) &&
	    ring_avail_write(impl) >= impl->period_frames * impl->frame_size) {
		pw_stream_trigger_process(impl->stream);
	}
}

static void on_process(void *userdata)
{
	struct impl *impl = userdata;

	if (!atomic_load_explicit(&impl->running, memory_order_acquire))
		return;

	while (ring_avail_write(impl) >= impl->frame_size) {
		if (impl->pending_len > 0) {
			size_t n = (SPA_MIN(impl->pending_len, ring_avail_write(impl)) / impl->frame_size) * impl->frame_size;
			if (n == 0)
				break;
			size_t written = ring_write(impl, impl->pending + impl->pending_off, n);
			impl->pending_off += written;
			impl->pending_len -= written;
			if (impl->pending_len > 0)
				break;
			impl->pending_off = 0;
			continue;
		}

		struct pw_buffer *b = pw_stream_dequeue_buffer(impl->stream);
		if (!b)
			break;

		struct spa_data *d = &b->buffer->datas[0];
		const uint8_t *src = d->data;
		uint32_t offset = d->chunk->offset;
		uint32_t size = d->chunk->size;

		if (src && size > 0 && offset < d->maxsize) {
			uint32_t avail = SPA_MIN(size, d->maxsize - offset);
			avail = (avail / impl->frame_size) * impl->frame_size;
			if (avail > 0) {
				size_t n = (SPA_MIN((size_t)avail, ring_avail_write(impl)) / impl->frame_size) * impl->frame_size;
				size_t written = (n > 0) ? ring_write(impl, src + offset, n) : 0;
				size_t rem = avail - written;
				if (rem > 0) {
					size_t copy_rem = SPA_MIN(rem, impl->pending_cap);
					if (copy_rem < rem)
						pw_log_warn("pending buffer overflow, dropping %zu bytes", rem - copy_rem);
					if (copy_rem > 0) {
						memcpy(impl->pending, src + offset + written, copy_rem);
						impl->pending_off = 0;
						impl->pending_len = copy_rem;
					}
				}
			}
		}
		pw_stream_queue_buffer(impl->stream, b);
	}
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
		aaudio_start(impl);
		break;
	case PW_STREAM_STATE_PAUSED:
	case PW_STREAM_STATE_UNCONNECTED:
	case PW_STREAM_STATE_ERROR:
		aaudio_stop(impl);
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
	aaudio_stop(impl);
	aaudio_close_stream(impl);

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
	aaudio_unload(&impl->api);
	free(impl->pending);
	free(impl->ring_buf);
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
				PW_STREAM_FLAG_RT_PROCESS |
				PW_STREAM_FLAG_DRIVER,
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
	struct impl *impl;
	const char *str;
	enum spa_audio_format format;
	uint32_t rate, channels;
	int res = 0;

	PW_LOG_TOPIC_INIT(mod_topic);

	impl = calloc(1, sizeof(*impl));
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
	impl->perf_mode = parse_perf_mode(pw_properties_get(props, "aaudio.performance.mode"));
	impl->req_buffer_frames = (int32_t)pw_properties_get_uint32(props, "aaudio.buffer.frames", 0);
	impl->no_close = pw_properties_get_bool(props, "aaudio.no.close", false);

	if (rate < 8000 || rate > 192000)
		rate = DEFAULT_RATE;
	if (channels < 1 || channels > 8)
		channels = DEFAULT_CHANNELS;

	if (rate == DEFAULT_RATE)
		impl->period_frames = DEFAULT_PERIOD_FRAMES;
	else
		impl->period_frames = ((size_t)rate * DEFAULT_PERIOD_FRAMES) / DEFAULT_RATE;
	if (impl->period_frames == 0)
		impl->period_frames = 256;

	impl->info = SPA_AUDIO_INFO_RAW_INIT(
		.format = format,
		.rate = rate,
		.channels = channels,
	);
	set_channel_positions(&impl->info, channels);
	impl->frame_size = format_sample_size(format) * channels;

	if ((res = aaudio_load(&impl->api)) < 0)
		goto error;

	impl->event_source = pw_loop_add_event(impl->main_loop, on_event, impl);
	if (!impl->event_source) {
		res = -errno;
		pw_log_error("pw_loop_add_event failed: %s", spa_strerror(res));
		goto error;
	}

	if ((res = aaudio_open_stream(impl)) < 0)
		goto error;

	/* Recompute period and buffer sizes using the negotiated stream parameters. */
	rate = impl->info.rate;
	channels = impl->info.channels;
	if (rate == DEFAULT_RATE)
		impl->period_frames = DEFAULT_PERIOD_FRAMES;
	else
		impl->period_frames = ((size_t)rate * DEFAULT_PERIOD_FRAMES) / DEFAULT_RATE;
	if (impl->period_frames == 0)
		impl->period_frames = 256;

	if (pw_properties_get(impl->stream_props, PW_KEY_NODE_LATENCY) == NULL)
		pw_properties_setf(impl->stream_props, PW_KEY_NODE_LATENCY,
				   "%zu/%u", impl->period_frames, rate);

	/* Size the ring buffer to at least 8 quantums (~170 ms at 48 kHz) rounded to pow2. */
	size_t min_bytes = SPA_MAX(impl->period_frames * 8, (size_t)8192) * impl->frame_size;
	impl->ring_cap = next_pow2(min_bytes);
	impl->ring_mask = impl->ring_cap - 1;
	impl->ring_buf = calloc(1, impl->ring_cap);
	if (!impl->ring_buf) {
		res = -errno;
		goto error;
	}

	impl->pending_cap = SPA_MAX(impl->period_frames * 4, (size_t)8192) * impl->frame_size;
	impl->pending = calloc(1, impl->pending_cap);
	if (!impl->pending) {
		res = -errno;
		goto error;
	}

	impl->core = pw_context_connect(impl->context,
					pw_properties_new(
						PW_KEY_CORE_NAME, "pipewire-module-aaudio-sink",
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

	pw_log_info("loaded AAudio sink (%u Hz, %u ch, ring=%zu bytes, no_close=%s)",
		    rate, channels, impl->ring_cap, impl->no_close ? "true" : "false");
	return 0;

error:
	impl_destroy(impl);
	return res;
}
