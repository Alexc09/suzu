// Streaming MP3 decoding from an open file descriptor, with dr_mp3 (public domain / MIT-0).
// Used by the app's song analysis instead of MediaCodec for MP3 files (AudioDecoder.kt).
#ifndef MP3_STREAM_H
#define MP3_STREAM_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct mp3_stream mp3_stream;

/*
 * Opens the MP3 in [fd] (read with pread from offset 0; the caller keeps owning the descriptor and
 * closes it after mp3_stream_close). Skips ID3v2, ID3v1 and APE tags and the Xing/Info frame, and
 * trims the encoder delay and padding a LAME/Xing header declares. Without one, drops the decoder's
 * own 529 samples at the start and adds 529 silent ones at the end, as Android's MediaCodec does. Returns NULL when the file is not
 * an MP3 the decoder can read.
 */
mp3_stream* mp3_stream_open_fd(int fd);

uint32_t mp3_stream_sample_rate(const mp3_stream* s);
uint32_t mp3_stream_channels(const mp3_stream* s);

/*
 * Length in frames (samples per channel) after trimming: exact when a Xing/Info header gives the
 * frame count, else estimated from the first frame's bitrate and the file size (as Android's
 * MediaExtractor does for constant-bitrate files). -1 when neither is known (free-format bitrate).
 */
int64_t mp3_stream_declared_frames(const mp3_stream* s);

/*
 * Decodes up to [max_frames] frames into [out] (interleaved float, channels * max_frames values).
 * Returns the frames written, 0 at the end, or -1 on a read error or when the channel count changes
 * mid-stream.
 */
int64_t mp3_stream_read(mp3_stream* s, float* out, int64_t max_frames);

/*
 * The first sample rate other than mp3_stream_sample_rate among the frames read so far (a joined file);
 * 0 while there is none. mp3_stream_read goes on after such a change, so the samples from there on play
 * too slowly or too fast at the first rate.
 */
uint32_t mp3_stream_other_rate(const mp3_stream* s);

void mp3_stream_close(mp3_stream* s);

#ifdef __cplusplus
}
#endif

#endif
