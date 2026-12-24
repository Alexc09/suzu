// Desktop test of mp3_encoder: made-up sound is encoded and read back with the app's own decoder.
//   cmake -S .. -B build -DMP3ENCODER_TESTS=ON && cmake --build build && ./build/mp3_encoder_test
//   ./build/mp3_encoder_test 6      also feeds 6 hours of sound and checks the memory (about 2 minutes)
// Exits 0 when every check passes.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>

#include "mp3_encoder.h"
#include "mp3_stream.h"

#define MOST_CHANNELS 2

static int failures = 0;

#define CHECK(cond, ...)                         \
    do {                                         \
        if (!(cond)) {                           \
            printf("  FAIL: " __VA_ARGS__);      \
            printf("\n");                        \
            failures++;                          \
        }                                        \
    } while (0)

typedef struct {
    float* samples;  // interleaved
    long frames;
    int rate, channels;
} sound;

static sound silence(long frames, int rate, int channels) {
    sound s = {calloc((size_t)frames * channels, sizeof(float)), frames, rate, channels};
    return s;
}

// A tone that rises and falls between 100 Hz and 8 kHz, with other speeds and levels left and right.
static sound sweeps(long frames, int rate, int channels) {
    sound s = silence(frames, rate, channels);
    double phase[MOST_CHANNELS] = {0, 0};
    for (long f = 0; f < frames; f++) {
        for (int c = 0; c < channels; c++) {
            double hz = 4050 - 3950 * cos(2 * M_PI * f / rate / (c == 0 ? 7 : 11));
            phase[c] += 2 * M_PI * hz / rate;
            s.samples[f * channels + c] = (float)((c == 0 ? 0.5 : 0.25) * sin(phase[c]));
        }
    }
    return s;
}

// Encodes in pieces of the given lengths (0-terminated, used in turn) into a temporary file.
static FILE* encode(const sound* s, const int* pieces) {
    FILE* file = tmpfile();
    mp3_encoder* e = mp3_encoder_open(s->rate, s->channels);
    CHECK(file != NULL && e != NULL, "open at %d Hz, %d channels", s->rate, s->channels);
    long done = 0;
    for (int i = 0; done < s->frames; i++) {
        if (pieces[i] == 0) i = 0;
        int count = pieces[i] < s->frames - done ? pieces[i] : (int)(s->frames - done);
        int room = mp3_encoder_write_bytes(count);
        uint8_t* out = malloc((size_t)room);
        int bytes = mp3_encoder_write(e, s->samples + done * s->channels, count, out, room);
        CHECK(bytes >= 0, "write gave %d", bytes);
        if (bytes > 0) fwrite(out, 1, (size_t)bytes, file);
        free(out);
        done += count;
    }
    uint8_t* out = malloc(MP3_ENCODER_FINISH_BYTES);  // on the heap, so that the sanitizer watches its end
    int bytes = mp3_encoder_finish(e, out, MP3_ENCODER_FINISH_BYTES);
    CHECK(bytes > 0, "finish gave %d", bytes);
    if (bytes > 0) fwrite(out, 1, (size_t)bytes, file);
    bytes = mp3_encoder_info_frame(e, out, MP3_ENCODER_FINISH_BYTES);
    CHECK(bytes > 0, "info frame gave %d", bytes);
    rewind(file);
    uint8_t header[4];
    CHECK(fread(header, 1, 4, file) == 4 && memcmp(header, out, 2) == 0, "no empty frame at the start");
    rewind(file);
    if (bytes > 0) fwrite(out, 1, (size_t)bytes, file);
    fflush(file);
    free(out);
    mp3_encoder_close(e);
    return file;
}

static sound decode(FILE* file) {
    sound s = {0};
    mp3_stream* in = mp3_stream_open_fd(fileno(file));
    CHECK(in != NULL, "the decoder can't open the MP3");
    if (in == NULL) return s;
    s.rate = (int)mp3_stream_sample_rate(in);
    s.channels = (int)mp3_stream_channels(in);
    long capacity = 0;
    for (;;) {
        if (s.frames + 4096 > capacity) {
            capacity = 2 * capacity + 4096;
            s.samples = realloc(s.samples, sizeof(float) * capacity * s.channels);
        }
        long got = (long)mp3_stream_read(in, s.samples + s.frames * s.channels, 4096);
        CHECK(got >= 0, "decode error");
        if (got <= 0) break;
        s.frames += got;
    }
    CHECK(mp3_stream_declared_frames(in) == s.frames, "the info frame declares %lld frames, %ld came out",
          (long long)mp3_stream_declared_frames(in), s.frames);
    mp3_stream_close(in);
    return s;
}

static long size_of(FILE* file) {
    fseek(file, 0, SEEK_END);
    return ftell(file);
}

static double power(const sound* s, int channel) {
    double sum = 0;
    for (long f = 0; f < s->frames; f++) sum += pow(s->samples[f * s->channels + channel], 2);
    return sum / s->frames;
}

static const int BLOCKS[] = {4096, 0};

static void check_one_minute(int rate, int channels) {
    sound in = sweeps(60L * rate, rate, channels);
    clock_t start = clock();
    FILE* file = encode(&in, BLOCKS);
    double seconds = (double)(clock() - start) / CLOCKS_PER_SEC;
    sound out = decode(file);
    CHECK(out.rate == rate && out.channels == channels, "came back as %d Hz, %d channels", out.rate, out.channels);
    CHECK(out.frames == in.frames, "%ld frames in, %ld out", in.frames, out.frames);
    double kbps = size_of(file) * 8.0 / 60 / 1000;
    CHECK(fabs(kbps - 320) < 1, "%.1f kbps", kbps);
    for (int c = 0; c < channels && out.frames == in.frames && out.channels == channels; c++) {
        double level = 10 * log10(power(&out, c) / power(&in, c));
        sound rest = silence(in.frames, rate, 1);
        for (long f = 0; f < in.frames; f++)
            rest.samples[f] = out.samples[f * channels + c] - in.samples[f * channels + c];
        // Only small when no sample is shifted and the channels are not swapped.
        double noise = 10 * log10(power(&rest, 0) / power(&in, c));
        printf("%d Hz, %d ch, channel %d: %ld frames, level %+.3f dB, difference %.1f dB, %.2f s to encode\n", rate,
               channels, c, out.frames, level, noise, seconds);
        CHECK(fabs(level) < 0.05, "level is off by %.3f dB", level);
        CHECK(noise < -30, "the difference is %.1f dB", noise);
        free(rest.samples);
    }
    fclose(file);
    free(in.samples);
    free(out.samples);
}

static void check_clicks_stay_in_place(int rate, int channels) {
    const long frames = 10000, clicks[] = {100, 9900};
    sound in = silence(frames, rate, channels);
    for (int i = 0; i < 2; i++)
        for (int c = 0; c < channels; c++) in.samples[clicks[i] * channels + c] = 0.8f;
    FILE* file = encode(&in, BLOCKS);
    sound out = decode(file);
    CHECK(out.frames == frames, "clicks: %ld frames", out.frames);
    for (int i = 0; i < 2 && out.frames == frames; i++) {
        long loudest = i * frames / 2;
        for (long f = i * frames / 2; f < (i + 1) * frames / 2; f++)
            if (fabsf(out.samples[f * channels]) > fabsf(out.samples[loudest * channels])) loudest = f;
        CHECK(loudest == clicks[i], "the click at %ld came out at %ld", clicks[i], loudest);
    }
    fclose(file);
    free(in.samples);
    free(out.samples);
}

static void check_short_lengths(void) {
    const long lengths[] = {1, 2, 287, 288, 575, 576, 577, 1151, 1152, 1153, 2303, 2304, 2305, 5000};
    for (size_t i = 0; i < sizeof lengths / sizeof lengths[0]; i++) {
        for (int channels = 1; channels <= 2; channels++) {
            sound in = sweeps(lengths[i], 44100, channels);
            FILE* file = encode(&in, BLOCKS);
            sound out = decode(file);
            CHECK(out.frames == in.frames, "%ld frames in, %ld out", in.frames, out.frames);
            fclose(file);
            free(in.samples);
            free(out.samples);
        }
    }
}

static void check_piece_length_does_not_matter(void) {
    const int odd[] = {1, 7, 1151, 1152, 1153, 3, 9000, 0};
    sound in = sweeps(200000, 48000, 2);
    FILE* a = encode(&in, BLOCKS);
    FILE* b = encode(&in, odd);
    long size = size_of(a);
    CHECK(size == size_of(b), "%ld or %ld bytes", size, size_of(b));
    rewind(a);
    rewind(b);
    int differ = 0;
    for (long i = 0; i < size; i++) differ |= fgetc(a) != fgetc(b);
    CHECK(!differ, "other pieces give another file");
    fclose(a);
    fclose(b);
    free(in.samples);
}

static void check_bad_samples(void) {
    sound bad = sweeps(44100, 44100, 2), zeroed = sweeps(44100, 44100, 2);
    const float wrong[] = {NAN, INFINITY, -INFINITY};
    for (long f = 0; f < bad.frames; f += 100) {
        bad.samples[2 * f] = wrong[f / 100 % 3];
        zeroed.samples[2 * f] = 0;
    }
    FILE* a = encode(&bad, BLOCKS);
    FILE* b = encode(&zeroed, BLOCKS);
    CHECK(size_of(a) == size_of(b), "bad samples: another size");
    sound out_a = decode(a), out_b = decode(b);
    CHECK(out_a.frames == out_b.frames &&
              memcmp(out_a.samples, out_b.samples, sizeof(float) * 2 * out_a.frames) == 0,
          "bad samples are not taken as 0");
    fclose(a);
    fclose(b);
    free(bad.samples);
    free(out_a.samples);
    free(out_b.samples);

    // Far too loud everywhere: still a whole MP3.
    for (long i = 0; i < 2 * zeroed.frames; i++) zeroed.samples[i] = i % 3 == 0 ? 3e38f : -1e30f;
    FILE* loud = encode(&zeroed, BLOCKS);
    sound out = decode(loud);
    CHECK(out.frames == zeroed.frames, "too loud: %ld frames", out.frames);
    fclose(loud);
    free(out.samples);
    free(zeroed.samples);
}

static void check_wrong_use(void) {
    const int rates[] = {0, -1, 8000, 22050, 24000, 44099, 88200, 96000, 192000};
    for (size_t i = 0; i < sizeof rates / sizeof rates[0]; i++)
        CHECK(mp3_encoder_open(rates[i], 2) == NULL, "%d Hz was taken", rates[i]);
    for (int channels = -1; channels <= 6; channels++)
        if (channels != 1 && channels != 2)
            CHECK(mp3_encoder_open(44100, channels) == NULL, "%d channels were taken", channels);

    float samples[2 * 100] = {0};
    static uint8_t out[MP3_ENCODER_FINISH_BYTES + 1000];
    const int size = sizeof out;
    CHECK(mp3_encoder_write(NULL, samples, 100, out, size) == MP3_ENCODER_BAD_ARGUMENT, "write to NULL");
    CHECK(mp3_encoder_finish(NULL, out, size) == MP3_ENCODER_BAD_ARGUMENT, "finish of NULL");
    CHECK(mp3_encoder_info_frame(NULL, out, size) == MP3_ENCODER_BAD_ARGUMENT, "info frame of NULL");
    mp3_encoder_close(NULL);

    mp3_encoder* e = mp3_encoder_open(44100, 2);
    CHECK(mp3_encoder_finish(e, out, size) == MP3_ENCODER_WRONG_ORDER, "finish without sound");
    CHECK(mp3_encoder_info_frame(e, out, size) == MP3_ENCODER_WRONG_ORDER, "info frame before finish");
    CHECK(mp3_encoder_write(e, NULL, 100, out, size) == MP3_ENCODER_BAD_ARGUMENT, "no samples");
    CHECK(mp3_encoder_write(e, samples, 100, NULL, size) == MP3_ENCODER_BAD_ARGUMENT, "no output");
    const int counts[] = {0, -1, INT32_MIN, MP3_ENCODER_MAX_WRITE_FRAMES + 1, INT32_MAX};
    for (int i = 0; i < 5; i++) {
        CHECK(mp3_encoder_write_bytes(counts[i]) == MP3_ENCODER_BAD_ARGUMENT, "room for %d frames", counts[i]);
        CHECK(mp3_encoder_write(e, samples, counts[i], out, size) == MP3_ENCODER_BAD_ARGUMENT, "%d frames", counts[i]);
    }
    const int needed = mp3_encoder_write_bytes(100);
    const int small[] = {needed - 1, 1, 0, -1};
    for (int i = 0; i < 4; i++)
        CHECK(mp3_encoder_write(e, samples, 100, out, small[i]) == MP3_ENCODER_BUFFER_TOO_SMALL, "room %d", small[i]);
    CHECK(mp3_encoder_write(e, samples, 100, out, needed) >= 0, "a write after the errors");
    CHECK(mp3_encoder_finish(e, out, MP3_ENCODER_FINISH_BYTES - 1) == MP3_ENCODER_BUFFER_TOO_SMALL, "small finish");
    CHECK(mp3_encoder_finish(e, out, size) > 0, "finish after the errors");
    CHECK(mp3_encoder_finish(e, out, size) == MP3_ENCODER_WRONG_ORDER, "a second finish");
    CHECK(mp3_encoder_write(e, samples, 100, out, size) == MP3_ENCODER_WRONG_ORDER, "a write after finish");
    CHECK(mp3_encoder_info_frame(e, out, 100) == MP3_ENCODER_BUFFER_TOO_SMALL, "small info frame");
    CHECK(mp3_encoder_info_frame(e, out, size) > 0, "info frame after the errors");
    mp3_encoder_close(e);

    e = mp3_encoder_open(44100, 1);  // closed in the middle
    CHECK(mp3_encoder_write(e, samples, 200, out, size) >= 0, "mono write");
    mp3_encoder_close(e);
}

static long peak_memory(void) {
    struct rusage usage;
    getrusage(RUSAGE_SELF, &usage);
#ifdef __APPLE__
    return usage.ru_maxrss / 1024;
#else
    return usage.ru_maxrss;
#endif
}

static uint32_t big_endian(const uint8_t* b) {
    return (uint32_t)b[0] << 24 | (uint32_t)b[1] << 16 | (uint32_t)b[2] << 8 | b[3];
}

static void check_hours(double hours) {
    const int rate = 44100;
    sound minute = sweeps(60L * rate, rate, 2);
    const long pieces = (long)(hours * 3600 * rate / 4096), warm_up = 60L * rate / 4096;
    mp3_encoder* e = mp3_encoder_open(rate, 2);
    const int room = mp3_encoder_write_bytes(4096);
    uint8_t* out = malloc((size_t)room);
    long before = 0;
    long long total = 0;
    for (long i = 0; i < pieces; i++) {
        long at = i * 4096 % (minute.frames - 4096);
        int bytes = mp3_encoder_write(e, minute.samples + 2 * at, 4096, out, room);
        if (bytes < 0) {
            CHECK(0, "write %ld gave %d", i, bytes);
            break;
        }
        total += bytes;
        if (i == warm_up) before = peak_memory();
    }
    long grown = peak_memory() - before;
    total += mp3_encoder_finish(e, out, room);
    int bytes = mp3_encoder_info_frame(e, out, room);
    // Behind the 4-byte header and 32 bytes of side information: "Info", flags, frames, bytes.
    CHECK(bytes > 0 && memcmp(out + 36, "Info", 4) == 0, "no info frame");
    long blocks = big_endian(out + 44);
    CHECK(blocks >= pieces * 4096 / 1152 + 1 && blocks <= pieces * 4096 / 1152 + 3, "%ld MP3 frames", blocks);
    CHECK(big_endian(out + 48) == total, "%u of %lld bytes", big_endian(out + 48), total);
    printf("%.1f hours: %lld bytes, memory grew by %ld KB after the first minute\n", hours, total, grown);
    CHECK(grown < 512, "memory grew by %ld KB", grown);
    mp3_encoder_close(e);
    free(out);
    free(minute.samples);
}

int main(int argc, char** argv) {
    const int rates[] = {44100, 48000, 32000};
    for (int r = 0; r < 3; r++) {
        for (int channels = 1; channels <= 2; channels++) {
            check_one_minute(rates[r], channels);
            check_clicks_stay_in_place(rates[r], channels);
        }
    }
    check_short_lengths();
    check_piece_length_does_not_matter();
    check_bad_samples();
    check_wrong_use();
    if (argc > 1) check_hours(atof(argv[1]));
    printf(failures == 0 ? "All checks passed\n" : "%d checks failed\n", failures);
    return failures == 0 ? 0 : 1;
}
