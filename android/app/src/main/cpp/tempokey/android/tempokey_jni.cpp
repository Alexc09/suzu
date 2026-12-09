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

namespace {
struct BeatProgress { JNIEnv* env; jobject listener; jmethodID method; };

int onBeatProgress(void* context, float done) {
  auto* p = static_cast<BeatProgress*>(context);
  jboolean goOn = p->env->CallBooleanMethod(p->listener, p->method, (jfloat)done);
  return !p->env->ExceptionCheck() && goOn;
}
}  // namespace

// EssentiaBeatFinder.nativeBeats(samples, count, sampleRate, progress: BeatProgress, key: Array<String?>): FloatArray?
// The beats in seconds, with the key in key[0]; null when it was stopped or failed.
extern "C" JNIEXPORT jfloatArray JNICALL
Java_dev_musicplayer_music_1player_analysis_chords_EssentiaBeatFinder_nativeBeats(
    JNIEnv* env, jclass, jfloatArray samples, jint count, jint sampleRate, jobject progress, jobjectArray key) {
  if (samples == nullptr || count <= 0 || count > env->GetArrayLength(samples)) return nullptr;
  jmethodID method = env->GetMethodID(env->GetObjectClass(progress), "onProgress", "(F)Z");
  if (method == nullptr) return nullptr;
  jfloat* x = env->GetFloatArrayElements(samples, nullptr);
  if (x == nullptr) return nullptr;
  BeatProgress context{env, progress, method};
  float* beats = nullptr;
  long n = 0;
  char name[16] = "";
  int rc = tempokey_beats(x, count, sampleRate, onBeatProgress, &context, &beats, &n, name);
  env->ReleaseFloatArrayElements(samples, x, JNI_ABORT);
  if (rc < 0) TK_LOG("tempokey_beats failed (%d): %s", rc, tempokey_error_message());
  if (rc != 0 || env->ExceptionCheck()) { tempokey_free_beats(beats); return nullptr; }
  jfloatArray out = env->NewFloatArray((jsize)n);
  if (out != nullptr && n > 0) env->SetFloatArrayRegion(out, 0, (jsize)n, beats);
  tempokey_free_beats(beats);
  if (out != nullptr) env->SetObjectArrayElement(key, 0, env->NewStringUTF(name));
  return out;
}
