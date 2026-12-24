// The dr_mp3 backend of mp3_stream.h.
#define DR_MP3_IMPLEMENTATION
// Decode to float inside dr_mp3 (as MediaCodec's float output and ffmpeg do), not to 16-bit first.
#define DR_MP3_FLOAT_OUTPUT
#define DR_MP3_NO_STDIO
#include "dr_mp3.h"

#include "mp3_stream_backends.h"

#include <errno.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>

// One MPEG-1 Layer III frame.
#define MAX_FRAMES_PER_STEP 1152

typedef struct dr_stream {
    drmp3 mp3;
    // dr_mp3 copies a frame whose channel count differs from the first frame's with the first one's
    // layout, reading up to one frame of samples past its frame buffer. This keeps that read inside
    // our own allocation; the read reports the change as an error.
    float overread_guard[DRMP3_MAX_SAMPLES_PER_FRAME];
    int fd;
    int64_t position;
    int64_t size;
    int read_failed;
    int64_t declared_frames;
    uint32_t other_rate;
} dr_stream;

static size_t on_read(void* user, void* out, size_t bytes) {
    dr_stream* s = (dr_stream*)user;
    size_t done = 0;
    while (done < bytes) {
        ssize_t got = pread(s->fd, (char*)out + done, bytes - done, (off_t)s->position);
        if (got < 0) {
            if (errno == EINTR) continue;
            s->read_failed = 1;
            break;
        }
        if (got == 0) break;  // end of file
        done += (size_t)got;
        s->position += got;
    }
    return done;
}

static drmp3_bool32 on_seek(void* user, int offset, drmp3_seek_origin origin) {
    dr_stream* s = (dr_stream*)user;
    int64_t base = origin == DRMP3_SEEK_SET ? 0 : origin == DRMP3_SEEK_CUR ? s->position : s->size;
    int64_t target = base + offset;
    if (target < 0 || target > s->size) return DRMP3_FALSE;
    s->position = target;
    return DRMP3_TRUE;
}

static drmp3_bool32 on_tell(void* user, drmp3_int64* cursor) {
    *cursor = ((dr_stream*)user)->position;
    return DRMP3_TRUE;
}

void dr_stream_close(void* handle);

// Frames of a constant-bitrate file without a Xing/Info frame count, from the first frame header's
// bitrate and the bytes between the first frame and the end of the audio (before any ID3v1/APE tag).
static int64_t estimate_frames(dr_stream* s) {
    uint8_t buf[4096];
    int64_t start = (int64_t)s->mp3.streamStartOffset;
    int64_t end = s->mp3.streamLength == DRMP3_UINT64_MAX ? s->size : (int64_t)s->mp3.streamLength;
    ssize_t got = pread(s->fd, buf, sizeof buf, (off_t)start);
    for (ssize_t i = 0; i + DRMP3_HDR_SIZE <= got; i++) {
        const uint8_t* h = buf + i;
        if (!drmp3_hdr_valid(h) || drmp3_hdr_sample_rate_hz(h) != s->mp3.sampleRate) continue;
        unsigned kbps = drmp3_hdr_bitrate_kbps(h);
        if (kbps == 0) return -1;  // free format: no bitrate in the header
        double seconds = (double)(end - (start + i)) * 8.0 / (kbps * 1000.0);
        return seconds > 0 ? (int64_t)(seconds * s->mp3.sampleRate) : -1;
    }
    return -1;
}

void* dr_stream_open(int fd, mp3_stream_info* info) {
    struct stat st;
    if (fstat(fd, &st) != 0) return NULL;
    dr_stream* s = (dr_stream*)calloc(1, sizeof(dr_stream));
    if (s == NULL) return NULL;
    s->fd = fd;
    s->size = (int64_t)st.st_size;
    // A failed drmp3_init frees what it allocated itself (calling drmp3_uninit then would free twice).
    if (!drmp3_init(&s->mp3, on_read, on_seek, on_tell, NULL, s, NULL)) {
        free(s);
        return NULL;
    }
    if (s->read_failed || s->mp3.channels < 1 || s->mp3.sampleRate == 0) {
        dr_stream_close(s);
        return NULL;
    }
    if (s->mp3.totalPCMFrameCount != DRMP3_UINT64_MAX) {
        int64_t trim = (int64_t)s->mp3.delayInPCMFrames + s->mp3.paddingInPCMFrames;
        int64_t total = (int64_t)s->mp3.totalPCMFrameCount;
        s->declared_frames = total > trim ? total - trim : 0;
    } else {
        s->declared_frames = estimate_frames(s);
    }
    info->sample_rate = s->mp3.sampleRate;
    info->channels = s->mp3.channels;
    info->declared_frames = s->declared_frames;
    info->has_encoder_delay = s->mp3.delayInPCMFrames > 0;
    return s;
}

int64_t dr_stream_read(void* handle, float* out, int64_t max_frames) {
    dr_stream* s = (dr_stream*)handle;
    int64_t done = 0;
    // At most one MP3 frame's worth per call, so dr_mp3 decodes at most one new frame each time and
    // a change of channel count is caught right after the frame that has it.
    while (done < max_frames) {
        int64_t step = max_frames - done < MAX_FRAMES_PER_STEP ? max_frames - done : MAX_FRAMES_PER_STEP;
        drmp3_uint64 got = drmp3_read_pcm_frames_f32(&s->mp3, (drmp3_uint64)step, out + done * s->mp3.channels);
        if (s->read_failed) return -1;
        // dr_mp3 would have copied that frame with the first frame's layout: the samples are wrong.
        // Rare (a broken file or a joined stream).
        if (s->mp3.mp3FrameChannels != s->mp3.channels) return -1;
        if (got == 0) break;
        if (s->other_rate == 0 && s->mp3.mp3FrameSampleRate != s->mp3.sampleRate) s->other_rate = s->mp3.mp3FrameSampleRate;
        done += (int64_t)got;
    }
    return done;
}

uint32_t dr_stream_other_rate(const void* handle) { return ((const dr_stream*)handle)->other_rate; }

void dr_stream_close(void* handle) {
    dr_stream* s = (dr_stream*)handle;
    if (s == NULL) return;
    drmp3_uninit(&s->mp3);
    free(s);
}
