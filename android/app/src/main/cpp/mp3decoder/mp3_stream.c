// See mp3_stream.h: picks the backend and keeps the stream's format.
#include "mp3_stream_backends.h"

#include <stdlib.h>

struct mp3_stream {
    int backend;
    void* handle;
    mp3_stream_info info;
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
    return s;
}

uint32_t mp3_stream_sample_rate(const mp3_stream* s) { return s->info.sample_rate; }

uint32_t mp3_stream_channels(const mp3_stream* s) { return s->info.channels; }

int64_t mp3_stream_declared_frames(const mp3_stream* s) { return s->info.declared_frames; }

int64_t mp3_stream_read(mp3_stream* s, float* out, int64_t max_frames) {
    if (max_frames <= 0) return 0;
    return s->backend == MP3_BACKEND_MINIMP3 ? mini_stream_read(s->handle, out, max_frames)
                                             : dr_stream_read(s->handle, out, max_frames);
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
