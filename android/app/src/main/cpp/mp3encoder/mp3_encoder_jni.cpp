// JNI glue for dev.musicplayer.music_player.songfile.NativeMp3Encoder (Kotlin). See mp3_encoder.h.
#include <jni.h>

#include <new>

#include "mp3_encoder.h"

namespace {

constexpr jint kMaxFrames = 4096;  // Mp3EncoderLibrary.MAX_WRITE_FRAMES
constexpr jint kMaxChannels = 2;
constexpr jint kOutBytes = kMaxFrames + kMaxFrames / 4 + 1 + MP3_ENCODER_FINISH_BYTES;  // mp3_encoder_write_bytes

// An encoder with the buffers between it and the Kotlin arrays, so that no call allocates.
struct Session {
  mp3_encoder* encoder;
  jint channels;
  float samples[kMaxFrames * kMaxChannels];
  uint8_t out[kOutBytes];
};

Session* sessionOf(jlong handle) { return reinterpret_cast<Session*>(handle); }

// Hands the [bytes] in session->out (or an error code) to Kotlin.
jint handOver(JNIEnv* env, const Session* session, jint bytes, jbyteArray out) {
  if (bytes > 0) env->SetByteArrayRegion(out, 0, bytes, reinterpret_cast<const jbyte*>(session->out));
  return bytes;
}

bool hasRoom(JNIEnv* env, jbyteArray out, jint bytes) { return env->GetArrayLength(out) >= bytes; }

}  // namespace

// external fun open(sampleRate: Int, channels: Int): Long
// Returns 0 when MP3 can't have this sample rate or channel count, or without memory.
extern "C" JNIEXPORT jlong JNICALL
Java_dev_musicplayer_music_1player_songfile_NativeMp3Encoder_open(JNIEnv*, jobject, jint sampleRate, jint channels) {
  mp3_encoder* encoder = mp3_encoder_open(sampleRate, channels);
  if (encoder == nullptr) return 0;
  auto* session = new (std::nothrow) Session;
  if (session == nullptr) {
    mp3_encoder_close(encoder);
    return 0;
  }
  session->encoder = encoder;
  session->channels = channels;
  return reinterpret_cast<jlong>(session);
}

// external fun write(handle: Long, samples: FloatArray, firstFrame: Int, frames: Int, out: ByteArray): Int
// Bytes written to out, or an error code of mp3_encoder.h.
extern "C" JNIEXPORT jint JNICALL
Java_dev_musicplayer_music_1player_songfile_NativeMp3Encoder_write(JNIEnv* env, jobject, jlong handle,
                                                                   jfloatArray samples, jint firstFrame, jint frames,
                                                                   jbyteArray out) {
  Session* session = sessionOf(handle);
  if (session == nullptr || samples == nullptr || out == nullptr) return MP3_ENCODER_BAD_ARGUMENT;
  if (firstFrame < 0 || frames <= 0 || frames > kMaxFrames) return MP3_ENCODER_BAD_ARGUMENT;
  const jlong end = (static_cast<jlong>(firstFrame) + frames) * session->channels;
  if (end > env->GetArrayLength(samples)) return MP3_ENCODER_BAD_ARGUMENT;
  if (!hasRoom(env, out, mp3_encoder_write_bytes(frames))) return MP3_ENCODER_BUFFER_TOO_SMALL;
  env->GetFloatArrayRegion(samples, firstFrame * session->channels, frames * session->channels, session->samples);
  return handOver(env, session, mp3_encoder_write(session->encoder, session->samples, frames, session->out, kOutBytes),
                  out);
}

// external fun finish(handle: Long, out: ByteArray): Int
// Bytes written to out, or an error code of mp3_encoder.h.
extern "C" JNIEXPORT jint JNICALL
Java_dev_musicplayer_music_1player_songfile_NativeMp3Encoder_finish(JNIEnv* env, jobject, jlong handle, jbyteArray out) {
  Session* session = sessionOf(handle);
  if (session == nullptr || out == nullptr) return MP3_ENCODER_BAD_ARGUMENT;
  if (!hasRoom(env, out, MP3_ENCODER_FINISH_BYTES)) return MP3_ENCODER_BUFFER_TOO_SMALL;
  return handOver(env, session, mp3_encoder_finish(session->encoder, session->out, kOutBytes), out);
}

// external fun infoFrame(handle: Long, out: ByteArray): Int
// Bytes written to out, or an error code of mp3_encoder.h.
extern "C" JNIEXPORT jint JNICALL
Java_dev_musicplayer_music_1player_songfile_NativeMp3Encoder_infoFrame(JNIEnv* env, jobject, jlong handle,
                                                                       jbyteArray out) {
  Session* session = sessionOf(handle);
  if (session == nullptr || out == nullptr) return MP3_ENCODER_BAD_ARGUMENT;
  if (!hasRoom(env, out, MP3_ENCODER_FINISH_BYTES)) return MP3_ENCODER_BUFFER_TOO_SMALL;
  return handOver(env, session, mp3_encoder_info_frame(session->encoder, session->out, kOutBytes), out);
}

// external fun close(handle: Long)
extern "C" JNIEXPORT void JNICALL
Java_dev_musicplayer_music_1player_songfile_NativeMp3Encoder_close(JNIEnv*, jobject, jlong handle) {
  Session* session = sessionOf(handle);
  if (session == nullptr) return;
  mp3_encoder_close(session->encoder);
  delete session;
}
