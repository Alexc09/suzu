#include "mp3_encoder.h"

#include <math.h>
#include <stdarg.h>
#include <stdlib.h>

#include "lame.h"

#define BITRATE_KBPS 320
#define BLOCK_FRAMES 1152   // frames in one MP3 frame: what LAME is given at a time
#define LOUDEST_SAMPLE 8.0f  // +18 dB. LAME refuses the whole block for a sample beyond 4096.

enum state { WRITING, FINISHED, FAILED };

struct mp3_encoder {
    lame_t lame;
    int channels;
    int has_sound;
    enum state state;
    float left[BLOCK_FRAMES];
    float right[BLOCK_FRAMES];
};

// LAME prints its messages to stderr by default; the return codes say enough.
static void ignore_message(const char* format, va_list args) {
    (void)format;
    (void)args;
}

static lame_t open_lame(int sample_rate, int channels) {
    lame_t lame = lame_init();
    if (lame == NULL) return NULL;
    int refused = 0;
    refused |= lame_set_errorf(lame, ignore_message);
    refused |= lame_set_debugf(lame, ignore_message);
    refused |= lame_set_msgf(lame, ignore_message);
    refused |= lame_set_in_samplerate(lame, sample_rate);
    refused |= lame_set_out_samplerate(lame, sample_rate);  // never resample
    refused |= lame_set_num_channels(lame, channels);
    refused |= lame_set_mode(lame, channels == 1 ? MONO : JOINT_STEREO);
    refused |= lame_set_VBR(lame, vbr_off);
    refused |= lame_set_brate(lame, BITRATE_KBPS);
    refused |= lame_set_bWriteVbrTag(lame, 1);  // the info frame
    refused |= lame_set_findReplayGain(lame, 0);
    lame_set_write_id3tag_automatic(lame, 0);
    if (refused != 0 || lame_init_params(lame) != 0) {
        lame_close(lame);
        return NULL;
    }
    return lame;
}

mp3_encoder* mp3_encoder_open(int32_t sample_rate, int32_t channels) {
    if (sample_rate != 32000 && sample_rate != 44100 && sample_rate != 48000) return NULL;
    if (channels != 1 && channels != 2) return NULL;
    mp3_encoder* e = calloc(1, sizeof *e);
    if (e == NULL) return NULL;
    e->channels = channels;
    e->state = WRITING;
    e->lame = open_lame(sample_rate, channels);
    if (e->lame == NULL) {
        free(e);
        return NULL;
    }
    return e;
}

int32_t mp3_encoder_write_bytes(int32_t frames) {
    if (frames <= 0 || frames > MP3_ENCODER_MAX_WRITE_FRAMES) return MP3_ENCODER_BAD_ARGUMENT;
    return frames + frames / 4 + 1 + MP3_ENCODER_FINISH_BYTES;  // lame.h: 1.25 * frames + 7200
}

static float clean(float sample) {
    if (!isfinite(sample)) return 0.0f;
    if (sample > LOUDEST_SAMPLE) return LOUDEST_SAMPLE;
    if (sample < -LOUDEST_SAMPLE) return -LOUDEST_SAMPLE;
    return sample;
}

int32_t mp3_encoder_write(mp3_encoder* e, const float* samples, int32_t frames, uint8_t* out, int32_t out_size) {
    if (e == NULL || samples == NULL || out == NULL) return MP3_ENCODER_BAD_ARGUMENT;
    const int32_t needed = mp3_encoder_write_bytes(frames);
    if (needed < 0) return needed;
    if (e->state == FAILED) return MP3_ENCODER_FAILED;
    if (e->state != WRITING) return MP3_ENCODER_WRONG_ORDER;
    if (out_size < needed) return MP3_ENCODER_BUFFER_TOO_SMALL;

    int32_t written = 0;
    for (int32_t done = 0; done < frames;) {
        const int32_t left = frames - done;
        const int32_t count = left < BLOCK_FRAMES ? left : BLOCK_FRAMES;
        const float* block = samples + (size_t)done * e->channels;
        for (int32_t i = 0; i < count; i++) {
            e->left[i] = clean(block[i * e->channels]);
            e->right[i] = clean(block[i * e->channels + e->channels - 1]);
        }
        // The room left is never 0 (LAME would then not check it): `needed` covers every block.
        const int bytes = lame_encode_buffer_ieee_float(e->lame, e->left, e->right, count, out + written, out_size - written);
        if (bytes < 0) {
            e->state = FAILED;
            return MP3_ENCODER_FAILED;
        }
        written += bytes;
        done += count;
    }
    e->has_sound = 1;
    return written;
}

int32_t mp3_encoder_finish(mp3_encoder* e, uint8_t* out, int32_t out_size) {
    if (e == NULL || out == NULL) return MP3_ENCODER_BAD_ARGUMENT;
    if (e->state == FAILED) return MP3_ENCODER_FAILED;
    if (e->state != WRITING || !e->has_sound) return MP3_ENCODER_WRONG_ORDER;
    if (out_size < MP3_ENCODER_FINISH_BYTES) return MP3_ENCODER_BUFFER_TOO_SMALL;
    const int bytes = lame_encode_flush(e->lame, out, out_size);
    e->state = bytes < 0 ? FAILED : FINISHED;
    return bytes < 0 ? MP3_ENCODER_FAILED : bytes;
}

int32_t mp3_encoder_info_frame(const mp3_encoder* e, uint8_t* out, int32_t out_size) {
    if (e == NULL || out == NULL) return MP3_ENCODER_BAD_ARGUMENT;
    if (e->state == FAILED) return MP3_ENCODER_FAILED;
    if (e->state != FINISHED) return MP3_ENCODER_WRONG_ORDER;
    if (out_size < MP3_ENCODER_FINISH_BYTES) return MP3_ENCODER_BUFFER_TOO_SMALL;
    const size_t bytes = lame_get_lametag_frame(e->lame, out, (size_t)out_size);
    return bytes == 0 || bytes > (size_t)out_size ? MP3_ENCODER_FAILED : (int32_t)bytes;
}

void mp3_encoder_close(mp3_encoder* e) {
    if (e == NULL) return;
    lame_close(e->lame);
    free(e);
}
