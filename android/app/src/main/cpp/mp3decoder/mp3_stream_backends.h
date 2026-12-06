// The decoders behind mp3_stream.h (one file each). Internal to mp3decoder.
#ifndef MP3_STREAM_BACKENDS_H
#define MP3_STREAM_BACKENDS_H

#include "mp3_stream.h"

typedef struct {
    uint32_t sample_rate;
    uint32_t channels;
    int64_t declared_frames;
    int has_encoder_delay;  // a LAME/Xing header gave the delay, and the backend trims it
} mp3_stream_info;

void* dr_stream_open(int fd, mp3_stream_info* info);
int64_t dr_stream_read(void* handle, float* out, int64_t max_frames);
void dr_stream_close(void* handle);

void* mini_stream_open(int fd, mp3_stream_info* info);
int64_t mini_stream_read(void* handle, float* out, int64_t max_frames);
void mini_stream_close(void* handle);

#endif
