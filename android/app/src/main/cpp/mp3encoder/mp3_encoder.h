// Streaming MP3 encoding at 320 kbps with LAME (LGPL-2.0 or later).
// Used by the app to save a song as an MP3 file (Mp3Encoder.kt).
#ifndef MP3_ENCODER_H
#define MP3_ENCODER_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct mp3_encoder mp3_encoder;

// Errors. Each function below returns one of these (negative), or a number of bytes (0 or more).
enum {
    MP3_ENCODER_BAD_ARGUMENT = -1,      // a NULL, no frames, or too many frames for one call
    MP3_ENCODER_BUFFER_TOO_SMALL = -2,  // nothing was encoded: call again with a larger buffer
    MP3_ENCODER_WRONG_ORDER = -3,       // e.g. a write after finish, or finish without any sound
    MP3_ENCODER_FAILED = -4,            // LAME failed; this encoder can only be closed
};

// Most frames (samples per channel) one mp3_encoder_write takes.
#define MP3_ENCODER_MAX_WRITE_FRAMES (1 << 20)
// Always enough room for mp3_encoder_finish and for mp3_encoder_info_frame.
#define MP3_ENCODER_FINISH_BYTES 7200

/*
 * Starts an MP3 of 320 kbps (constant) at 32000, 44100 or 48000 Hz with 1 or 2 channels. Returns NULL for any other
 * rate (MP3 knows 320 kbps at these three only) or channel count, or without memory. No ID3 tags are written.
 */
mp3_encoder* mp3_encoder_open(int32_t sample_rate, int32_t channels);

/* Room mp3_encoder_write needs for [frames] frames, or MP3_ENCODER_BAD_ARGUMENT. */
int32_t mp3_encoder_write_bytes(int32_t frames);

/*
 * Encodes [frames] frames of [samples] (interleaved, full scale +/-1.0) into [out]. Returns the bytes
 * written, often 0, because MP3 works in blocks of 1152 frames. Samples that are not a number or
 * infinite become 0; anything beyond +/-8.0 is cut to that. [out_size] must be at least
 * mp3_encoder_write_bytes(frames).
 */
int32_t mp3_encoder_write(mp3_encoder* e, const float* samples, int32_t frames, uint8_t* out, int32_t out_size);

/* Writes the last bytes. [out_size] must be at least MP3_ENCODER_FINISH_BYTES. */
int32_t mp3_encoder_finish(mp3_encoder* e, uint8_t* out, int32_t out_size);

/*
 * After finish: the info frame ("LAME tag") with the length and the silence the encoder added at both
 * ends, which players cut off. The first bytes that write returned are an empty frame of the same
 * size: write this over it. [out_size] must be at least MP3_ENCODER_FINISH_BYTES.
 */
int32_t mp3_encoder_info_frame(const mp3_encoder* e, uint8_t* out, int32_t out_size);

/* Frees the encoder, finished or not. NULL is allowed. */
void mp3_encoder_close(mp3_encoder* e);

#ifdef __cplusplus
}
#endif

#endif
