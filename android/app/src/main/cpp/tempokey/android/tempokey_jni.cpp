// JNI glue for dev.musicplayer.music_player.analysis.TempoKeyNative (Kotlin; EssentiaSound guards the handles).
// Licence: AGPL-3.0 (links Essentia).
#include <jni.h>
#include <algorithm>
#include "tempokey.h"

#ifdef __ANDROID__
#include <android/log.h>
#define TK_LOG(...) __android_log_print(ANDROID_LOG_WARN, "tempokey", __VA_ARGS__)
#else
#define TK_LOG(...) ((void)0)
#endif

#define TK_JNI(type, name) extern "C" JNIEXPORT type JNICALL Java_dev_musicplayer_music_1player_analysis_TempoKeyNative_##name

namespace {
tempokey_sound* soundOf(jlong handle) { return reinterpret_cast<tempokey_sound*>(handle); }

struct BeatProgress { JNIEnv* env; jobject listener; jmethodID method; };

int onBeatProgress(void* context, float done) {
  auto* p = static_cast<BeatProgress*>(context);
  jboolean goOn = p->env->CallBooleanMethod(p->listener, p->method, (jfloat)done);
  return !p->env->ExceptionCheck() && goOn;
}
}  // namespace

// open(sampleRate: Int, expectedSamples: Long): Long
TK_JNI(jlong, open)(JNIEnv*, jobject, jint sampleRate, jlong expectedSamples) {
  tempokey_sound* sound = tempokey_sound_new(sampleRate, (long)expectedSamples);
  if (sound == nullptr) TK_LOG("tempokey_sound_new failed: %s", tempokey_error_message());
  return reinterpret_cast<jlong>(sound);
}

// push(sound: Long, samples: FloatArray, from: Int, count: Int): Boolean. The caller checked the range.
TK_JNI(jboolean, push)(JNIEnv* env, jobject, jlong handle, jfloatArray samples, jint from, jint count) {
  // Copied in small blocks, so the garbage collector never waits for the resampler.
  jfloat block[4096];
  const jint size = sizeof(block) / sizeof(block[0]);
  for (jint done = 0; done < count;) {
    const jint n = std::min(size, count - done);
    env->GetFloatArrayRegion(samples, from + done, n, block);
    if (env->ExceptionCheck()) return JNI_FALSE;
    const int rc = tempokey_sound_push(soundOf(handle), block, n);
    if (rc != 0) {
      TK_LOG("tempokey_sound_push failed (%d): %s", rc, tempokey_error_message());
      return JNI_FALSE;
    }
    done += n;
  }
  return JNI_TRUE;
}

// detect(sound: Long, out: DoubleArray): String?
// out[0] = bpm, out[1] = bpm confidence, out[2] = key strength; returns the key ("Eb major") or null on error.
TK_JNI(jstring, detect)(JNIEnv* env, jobject, jlong handle, jdoubleArray out) {
  tempokey_result r;
  const int rc = tempokey_sound_detect(soundOf(handle), &r);
  if (rc != 0) {
    TK_LOG("tempokey_sound_detect failed (%d): %s", rc, tempokey_error_message());
    return nullptr;
  }
  jdouble vals[3] = {r.bpm, r.bpm_confidence, r.key_strength};
  env->SetDoubleArrayRegion(out, 0, 3, vals);
  if (env->ExceptionCheck()) return nullptr;
  return env->NewStringUTF(r.key);
}

// beats(sound: Long, progress: BeatProgress, key: Array<String?>): FloatArray?
// The beats in seconds, with the key in key[0]; null when it was stopped or failed.
TK_JNI(jfloatArray, beats)(JNIEnv* env, jobject, jlong handle, jobject progress, jobjectArray key) {
  jmethodID method = env->GetMethodID(env->GetObjectClass(progress), "onProgress", "(F)Z");
  if (method == nullptr) return nullptr;
  BeatProgress context{env, progress, method};
  float* beats = nullptr;
  long n = 0;
  char name[16] = "";
  const int rc = tempokey_sound_beats(soundOf(handle), onBeatProgress, &context, &beats, &n, name);
  if (rc < 0) TK_LOG("tempokey_sound_beats failed (%d): %s", rc, tempokey_error_message());
  if (rc != 0 || env->ExceptionCheck()) { tempokey_free_beats(beats); return nullptr; }
  jfloatArray out = env->NewFloatArray((jsize)n);
  if (out != nullptr && n > 0) env->SetFloatArrayRegion(out, 0, (jsize)n, beats);
  tempokey_free_beats(beats);
  if (out != nullptr) env->SetObjectArrayElement(key, 0, env->NewStringUTF(name));
  return out;
}

// free(sound: Long)
TK_JNI(void, free)(JNIEnv*, jobject, jlong handle) { tempokey_sound_free(soundOf(handle)); }
