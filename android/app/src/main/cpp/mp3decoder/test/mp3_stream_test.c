// Desktop test of mp3_stream against the generated MP3s in fixtures/ (make_fixtures.sh):
//   cmake -S .. -B build -DMP3DECODER_TESTS=ON && cmake --build build && ./build/mp3_stream_test
// Exits 0 when every check passes.
#include <fcntl.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "mp3_stream.h"

#define SECONDS 1.5
#define CHUNK 4096

static int failures = 0;
static int backend = MP3_BACKEND_DR_MP3;

#define CHECK(cond, ...)                         \
    do {                                         \
        if (!(cond)) {                           \
            printf("  FAIL: " __VA_ARGS__);      \
            printf("\n");                        \
            failures++;                          \
        }                                        \
    } while (0)

// The sweep make_fixtures.sh encodes: 200 Hz rising to 4 kHz over 1.5 s, at half scale.
static double sweep(long n, int rate) {
    double t = (double)n / rate;
    return 0.5 * sin(2 * M_PI * (200 * t + 1266.6666666666667 * t * t));
}

typedef struct {
    float* mono;  // channel average, as AudioDecoder mixes it
    long frames;
    int rate, channels;
    long long declared;
    int error;
} decoded;

static int open_fixture(const char* name) {
    char path[1024];
    snprintf(path, sizeof path, "%s/%s", FIXTURES, name);
    int fd = open(path, O_RDONLY);
    if (fd < 0) printf("  cannot open %s\n", path);
    return fd;
}

static decoded decode(const char* name) {
    decoded d = {0};
    int fd = open_fixture(name);
    mp3_stream* s = fd < 0 ? NULL : mp3_stream_open_fd(fd, backend);
    if (s == NULL) {
        d.error = 1;
        if (fd >= 0) close(fd);
        return d;
    }
    d.rate = (int)mp3_stream_sample_rate(s);
    d.channels = (int)mp3_stream_channels(s);
    d.declared = mp3_stream_declared_frames(s);
    float* chunk = malloc(sizeof(float) * CHUNK * d.channels);
    long capacity = 1 << 16;
    d.mono = malloc(sizeof(float) * capacity);
    for (;;) {
        long got = (long)mp3_stream_read(s, chunk, CHUNK);
        if (got < 0) {
            d.error = 1;
            break;
        }
        if (got == 0) break;
        if (d.frames + got > capacity) {
            while (d.frames + got > capacity) capacity *= 2;
            d.mono = realloc(d.mono, sizeof(float) * capacity);
        }
        for (long f = 0; f < got; f++) {
            float sum = 0;
            for (int c = 0; c < d.channels; c++) sum += chunk[f * d.channels + c];
            d.mono[d.frames + f] = sum / d.channels;
        }
        d.frames += got;
    }
    free(chunk);
    mp3_stream_close(s);
    close(fd);
    return d;
}

// The lag (decoded sample index minus sweep index) where the decoded audio best matches the sweep,
// within +-max_lag, and the normalised correlation there.
static long best_lag(const decoded* d, long max_lag, double* correlation) {
    long best = 0;
    double best_value = -2;
    for (long lag = -max_lag; lag <= max_lag; lag++) {
        double xy = 0, xx = 0, yy = 0;
        for (long n = 0; n < d->frames; n++) {
            long i = n - lag;
            double x = (i >= 0 && i < (long)(SECONDS * d->rate)) ? sweep(i, d->rate) : 0;
            double y = d->mono[n];
            xy += x * y;
            xx += x * x;
            yy += y * y;
        }
        double value = xy / sqrt(xx * yy + 1e-30);
        if (value > best_value) {
            best_value = value;
            best = lag;
        }
    }
    *correlation = best_value;
    return best;
}

// A file with a LAME/Xing header: exact length, no delay, the sweep's own samples.
static void check_gapless(const char* name, int rate, int channels) {
    printf("%s\n", name);
    decoded d = decode(name);
    CHECK(!d.error, "decode failed");
    if (d.error) return;
    long expected = (long)(SECONDS * rate);
    CHECK(d.rate == rate, "rate %d, expected %d", d.rate, rate);
    CHECK(d.channels == channels, "channels %d, expected %d", d.channels, channels);
    CHECK(d.frames == expected, "frames %ld, expected %ld", d.frames, expected);
    CHECK(d.declared == expected, "declared %lld, expected %ld", d.declared, expected);
    double correlation;
    long lag = best_lag(&d, 1200, &correlation);
    CHECK(lag == 0, "starts %ld samples late", lag);
    CHECK(correlation > 0.99, "correlation with the sweep %.4f", correlation);
    printf("  frames %ld, declared %lld, lag %ld, correlation %.5f\n", d.frames, d.declared, lag, correlation);
    free(d.mono);
}

static void run_all(void) {
    check_gapless("cbr-44k-stereo-tags.mp3", 44100, 2);
    check_gapless("vbr-48k-mono.mp3", 48000, 1);
    check_gapless("vbr-32k-stereo.mp3", 32000, 2);

    // No Xing/LAME frame: nothing says how long the encoder delay is. As MediaCodec, only the
    // decoder's own 529 samples are dropped (LAME's 576 stay) and 529 silent ones end the song.
    printf("cbr-44k-noxing.mp3\n");
    decoded d = decode("cbr-44k-noxing.mp3");
    CHECK(!d.error, "decode failed");
    if (!d.error) {
        double correlation;
        long lag = best_lag(&d, 1200, &correlation);
        CHECK(lag == 576, "starts %ld samples late, expected 576", lag);
        for (long n = d.frames - 529; n < d.frames; n++) CHECK(d.mono[n] == 0, "sample %ld of the tail is not silent", n);
        CHECK(correlation > 0.99, "correlation with the sweep %.4f", correlation);
        CHECK(d.frames % 1152 == 0, "frames %ld are not whole MP3 frames", d.frames);
        CHECK(llabs(d.declared - d.frames) <= 1152, "declared %lld, decoded %ld", d.declared, d.frames);
        printf("  frames %ld, declared %lld, lag %ld, correlation %.5f\n", d.frames, d.declared, lag, correlation);
        free(d.mono);
    }

    printf("mono-then-stereo.mp3\n");
    d = decode("mono-then-stereo.mp3");
    CHECK(d.error, "a channel change mid-stream must be an error");
    CHECK(d.frames > 0 && d.frames < (long)(SECONDS * 44100) + 2304,
          "the mono part decodes before the error (%ld frames)", d.frames);
    free(d.mono);

    printf("not an MP3\n");
    char path[] = "/tmp/mp3_stream_test_XXXXXX";
    int fd = mkstemp(path);
    char text[8192];
    memset(text, 'x', sizeof text);
    CHECK(write(fd, text, sizeof text) == (ssize_t)sizeof text, "write");
    CHECK(mp3_stream_open_fd(fd, backend) == NULL, "a text file opened as an MP3");
    close(fd);
    unlink(path);
}

int main(void) {
    printf("== dr_mp3\n");
    backend = MP3_BACKEND_DR_MP3;
    run_all();
    printf("== minimp3\n");
    backend = MP3_BACKEND_MINIMP3;
    run_all();
    printf(failures ? "%d FAILED\n" : "all passed\n", failures);
    return failures ? 1 : 0;
}
