// JNI glue for dev.musicplayer.music_player.analysis.EssentiaTempoKeyDetector (Kotlin).
// Licence: AGPL-3.0 (links Essentia).
#include <jni.h>
#include "tempokey.h"

#ifdef __ANDROID__
#include <android/log.h>
#define TK_LOG(...) __android_log_print(ANDROID_LOG_WARN, "tempokey", __VA_ARGS__)
#else
#define TK_LOG(...) ((void)0)
#endif

// private external fun nativeDetect(samples: FloatArray, count: Int, sampleRate: Int, out: DoubleArray): String?
// Reads the first count samples (the Kotlin window buffer can be longer than the song).
// out[0] = bpm, out[1] = bpm confidence, out[2] = key strength; returns the key ("Eb major") or null on error.
extern "C" JNIEXPORT jstring JNICALL
Java_dev_musicplayer_music_1player_analysis_EssentiaTempoKeyDetector_nativeDetect(
    JNIEnv* env, jclass, jfloatArray samples, jint count, jint sampleRate, jdoubleArray out) {
  if (samples == nullptr || out == nullptr || env->GetArrayLength(out) < 3) return nullptr;
  if (count <= 0 || count > env->GetArrayLength(samples)) return nullptr;
  jsize n = count;
  jfloat* x = env->GetFloatArrayElements(samples, nullptr);   // not "critical": GC keeps running
  if (x == nullptr) return nullptr;                           // OutOfMemoryError is pending
  tempokey_result r;
  int rc = tempokey_detect(x, (long)n, (int)sampleRate, &r);
  env->ReleaseFloatArrayElements(samples, x, JNI_ABORT);      // read only: no copy back
  if (rc != 0) {
    TK_LOG("tempokey_detect failed (%d): %s", rc, tempokey_error_message());
    return nullptr;
  }
  jdouble vals[3] = {r.bpm, r.bpm_confidence, r.key_strength};
  env->SetDoubleArrayRegion(out, 0, 3, vals);
  return env->NewStringUTF(r.key);
}
