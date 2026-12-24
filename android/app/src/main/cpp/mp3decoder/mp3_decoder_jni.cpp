// JNI glue for dev.musicplayer.music_player.analysis.NativeMp3 (Kotlin). See mp3_stream.h.
#include <jni.h>

#include "mp3_stream.h"

namespace {
mp3_stream* streamOf(jlong handle) { return reinterpret_cast<mp3_stream*>(handle); }
}  // namespace

// external fun open(fd: Int, info: LongArray): Long
// info[0] = sample rate, info[1] = channels, info[2] = declared length in frames (-1 unknown).
// Returns 0 when the file is not an MP3 the decoder can read.
extern "C" JNIEXPORT jlong JNICALL
Java_dev_musicplayer_music_1player_analysis_NativeMp3_open(JNIEnv* env, jobject, jint fd, jlongArray info) {
  if (info == nullptr || env->GetArrayLength(info) < 3) return 0;
  mp3_stream* s = mp3_stream_open_fd(fd);
  if (s == nullptr) return 0;
  jlong values[3] = {static_cast<jlong>(mp3_stream_sample_rate(s)), static_cast<jlong>(mp3_stream_channels(s)),
                     static_cast<jlong>(mp3_stream_declared_frames(s))};
  env->SetLongArrayRegion(info, 0, 3, values);
  return reinterpret_cast<jlong>(s);
}

// external fun read(handle: Long, out: FloatArray, maxFrames: Int): Int
// Interleaved frames written to out, 0 at the end, -1 on error.
extern "C" JNIEXPORT jint JNICALL
Java_dev_musicplayer_music_1player_analysis_NativeMp3_read(JNIEnv* env, jobject, jlong handle, jfloatArray out,
                                                           jint maxFrames) {
  mp3_stream* s = streamOf(handle);
  if (s == nullptr || out == nullptr || maxFrames <= 0) return -1;
  const jint channels = static_cast<jint>(mp3_stream_channels(s));
  if (env->GetArrayLength(out) < static_cast<jlong>(maxFrames) * channels) return -1;
  // Decoded into the Kotlin array directly. Not a "critical" region: decoding reads the file, which
  // may block, and the garbage collector must keep running meanwhile.
  jfloat* samples = env->GetFloatArrayElements(out, nullptr);
  if (samples == nullptr) return -1;  // OutOfMemoryError is pending
  const int64_t frames = mp3_stream_read(s, samples, maxFrames);
  env->ReleaseFloatArrayElements(out, samples, frames > 0 ? 0 : JNI_ABORT);
  return static_cast<jint>(frames);
}

// external fun otherSampleRate(handle: Long): Int
// The first other sample rate among the frames read so far, 0 while there is none.
extern "C" JNIEXPORT jint JNICALL
Java_dev_musicplayer_music_1player_analysis_NativeMp3_otherSampleRate(JNIEnv*, jobject, jlong handle) {
  return static_cast<jint>(mp3_stream_other_rate(streamOf(handle)));
}

// external fun close(handle: Long)
extern "C" JNIEXPORT void JNICALL
Java_dev_musicplayer_music_1player_analysis_NativeMp3_close(JNIEnv*, jobject, jlong handle) {
  mp3_stream_close(streamOf(handle));
}
