// See mp3_stream.h: picks the backend and keeps the stream's format.
#include "mp3_stream_backends.h"

#include <stdlib.h>
#include <string.h>

// The MP3 decoder's own delay (synthesis filter bank), in samples per channel.
#define DECODER_DELAY 529

struct mp3_stream {
    int backend;
    void* handle;
    mp3_stream_info info;
    int64_t to_skip;     // frames still to drop at the start
    int64_t tail_left;   // silent frames still to add at the end
    int ended;
};

mp3_stream* mp3_stream_open_fd(int fd, int backend) {
    mp3_stream* s = (mp3_stream*)calloc(1, sizeof(mp3_stream));
    if (s == NULL) return NULL;
    s->backend = backend;
    s->handle = backend == MP3_BACKEND_MINIMP3 ? mini_stream_open(fd, &s->info) : dr_stream_open(fd, &s->info);
    if (s->handle == NULL) {
        free(s);
        return NULL;
    }
    // Without a LAME/Xing header nothing says how long the encoder delay is. Android's MediaCodec then
    // drops the decoder's own 529 samples at the start and adds as many silent ones at the end (same
    // length, measured on a Galaxy S23); doing the same keeps such songs' samples identical to it.
    if (!s->info.has_encoder_delay) {
        s->to_skip = DECODER_DELAY;
        s->tail_left = DECODER_DELAY;
    }
    return s;
}

uint32_t mp3_stream_sample_rate(const mp3_stream* s) { return s->info.sample_rate; }

uint32_t mp3_stream_channels(const mp3_stream* s) { return s->info.channels; }

int64_t mp3_stream_declared_frames(const mp3_stream* s) { return s->info.declared_frames; }

static int64_t backend_read(mp3_stream* s, float* out, int64_t max_frames) {
    return s->backend == MP3_BACKEND_MINIMP3 ? mini_stream_read(s->handle, out, max_frames)
                                             : dr_stream_read(s->handle, out, max_frames);
}

int64_t mp3_stream_read(mp3_stream* s, float* out, int64_t max_frames) {
    if (max_frames <= 0) return 0;
    const int64_t channels = s->info.channels;
    while (s->to_skip > 0) {
        int64_t step = s->to_skip < max_frames ? s->to_skip : max_frames;
        int64_t got = backend_read(s, out, step);
        if (got < 0) return -1;
        if (got == 0) break;
        s->to_skip -= got;
    }
    int64_t got = s->ended ? 0 : backend_read(s, out, max_frames);
    if (got < 0) return -1;
    if (got > 0) return got;
    s->ended = 1;
    int64_t tail = s->tail_left < max_frames ? s->tail_left : max_frames;
    memset(out, 0, sizeof(float) * (size_t)(tail * channels));
    s->tail_left -= tail;
    return tail;
}

void mp3_stream_close(mp3_stream* s) {
    if (s == NULL) return;
    if (s->backend == MP3_BACKEND_MINIMP3) {
        mini_stream_close(s->handle);
    } else {
        dr_stream_close(s->handle);
    }
    free(s);
}
