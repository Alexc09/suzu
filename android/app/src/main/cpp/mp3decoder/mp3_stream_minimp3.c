// The minimp3 backend of mp3_stream.h (minimp3_ex streaming with I/O callbacks).
#define MINIMP3_IMPLEMENTATION
#define MINIMP3_FLOAT_OUTPUT
#define MINIMP3_NO_STDIO
#include "minimp3_ex.h"

#include "mp3_stream_backends.h"

#include <errno.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>

typedef struct {
    mp3dec_ex_t dec;
    mp3dec_io_t io;
    int fd;
    uint64_t position;
    int64_t size;
    int read_failed;
    int channels;
} mini_stream;

static size_t on_read(void* out, size_t bytes, void* user) {
    mini_stream* s = (mini_stream*)user;
    size_t done = 0;
    while (done < bytes) {
        ssize_t got = pread(s->fd, (char*)out + done, bytes - done, (off_t)s->position);
        if (got < 0) {
            if (errno == EINTR) continue;
            s->read_failed = 1;
            break;
        }
        if (got == 0) break;
        done += (size_t)got;
        s->position += (uint64_t)got;
    }
    return done;
}

static int on_seek(uint64_t position, void* user) {
    mini_stream* s = (mini_stream*)user;
    if ((int64_t)position > s->size) return -1;
    s->position = position;
    return 0;
}

void* mini_stream_open(int fd, mp3_stream_info* info) {
    struct stat st;
    if (fstat(fd, &st) != 0) return NULL;
    mini_stream* s = (mini_stream*)calloc(1, sizeof(mini_stream));
    if (s == NULL) return NULL;
    s->fd = fd;
    s->size = (int64_t)st.st_size;
    s->io.read = on_read;
    s->io.read_data = s;
    s->io.seek = on_seek;
    s->io.seek_data = s;
    // MP3D_DO_NOT_SCAN: no pass over the whole file for its length when there is no Xing/Info header.
    if (mp3dec_ex_open_cb(&s->dec, &s->io, MP3D_DO_NOT_SCAN) != 0 || s->read_failed || s->dec.info.channels < 1 ||
        s->dec.info.hz <= 0) {
        mp3dec_ex_close(&s->dec);
        free(s);
        return NULL;
    }
    s->channels = s->dec.info.channels;
    info->has_encoder_delay = s->dec.start_delay > 0;
    info->sample_rate = (uint32_t)s->dec.info.hz;
    info->channels = (uint32_t)s->channels;
    if (s->dec.vbr_tag_found) {
        info->declared_frames = (int64_t)(s->dec.samples / (uint64_t)s->channels);
    } else if (s->dec.info.bitrate_kbps > 0) {
        double seconds = (double)(s->size - (int64_t)s->dec.start_offset) * 8.0 / (s->dec.info.bitrate_kbps * 1000.0);
        info->declared_frames = seconds > 0 ? (int64_t)(seconds * s->dec.info.hz) : -1;
    } else {
        info->declared_frames = -1;
    }
    return s;
}

int64_t mini_stream_read(void* handle, float* out, int64_t max_frames) {
    mini_stream* s = (mini_stream*)handle;
    size_t got = mp3dec_ex_read(&s->dec, out, (size_t)max_frames * (size_t)s->channels);
    // MP3D_E_DECODE: a frame with another sample rate, layer or channel count than the first.
    if (s->read_failed || (got < (size_t)max_frames * (size_t)s->channels && s->dec.last_error)) return -1;
    return (int64_t)(got / (size_t)s->channels);
}

void mini_stream_close(void* handle) {
    mini_stream* s = (mini_stream*)handle;
    if (s == NULL) return;
    mp3dec_ex_close(&s->dec);
    free(s);
}
