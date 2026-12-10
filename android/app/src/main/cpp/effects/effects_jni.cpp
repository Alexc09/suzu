// JNI glue for dev.musicplayer.music_player.sound.NativeEffects (Kotlin). See effects_engine.h.
#include <jni.h>

#include "effects_engine.h"

#define NATIVE_EFFECTS(name) Java_dev_musicplayer_music_1player_sound_NativeEffects_##name

namespace {
EffectsEngine& EngineOf(jlong handle) { return *reinterpret_cast<EffectsEngine*>(handle); }

// settings: one float per Setting (effect_settings.h), NaN = standard. A shorter array leaves the rest standard. Copies
// into the stack, so the audio thread does not allocate.
Settings SettingsOf(JNIEnv* env, jfloatArray settings) {
    Settings values = StandardSettings();
    if (settings == nullptr) return values;
    const jsize count = std::min<jsize>(env->GetArrayLength(settings), kSettingCount);
    env->GetFloatArrayRegion(settings, 0, count, values.data());
    return values;
}
}  // namespace

extern "C" {

JNIEXPORT jlong JNICALL NATIVE_EFFECTS(create)(JNIEnv*, jobject) { return reinterpret_cast<jlong>(new EffectsEngine()); }

JNIEXPORT void JNICALL NATIVE_EFFECTS(destroy)(JNIEnv*, jobject, jlong handle) { delete &EngineOf(handle); }

JNIEXPORT void JNICALL NATIVE_EFFECTS(start)(JNIEnv*, jobject, jlong handle, jint rate, jboolean isFresh) {
    EngineOf(handle).Start(rate, isFresh);
}

JNIEXPORT void JNICALL NATIVE_EFFECTS(setTargets)(JNIEnv* env, jobject, jlong handle, jfloat vocals, jfloat width, jfloat lofi, jfloat chorus,
                                                  jfloat flanger, jfloat delay, jfloat reverb, jint room, jfloat beatSeconds, jfloat level,
                                                  jfloatArray settings, jfloat compressor, jfloat eightD, jfloat filter, jfloat phaser) {
    EngineOf(handle).SetTargets({vocals, width, lofi, chorus, flanger, delay, reverb, room, beatSeconds, level, SettingsOf(env, settings),
                                 compressor, eightD, filter, phaser});
}

// sound: a direct buffer of interleaved floats, changed in place.
JNIEXPORT jboolean JNICALL NATIVE_EFFECTS(process)(JNIEnv* env, jobject, jlong handle, jobject sound, jint frames, jint channels) {
    return EngineOf(handle).Process(static_cast<float*>(env->GetDirectBufferAddress(sound)), frames, channels);
}

JNIEXPORT jboolean JNICALL NATIVE_EFFECTS(prepare)(JNIEnv* env, jobject, jlong handle, jint rate, jboolean isAnyOn, jint roomInUse,
                                                   jfloatArray settings) {
    return EngineOf(handle).Prepare(rate, isAnyOn, roomInUse, SettingsOf(env, settings));
}

}  // extern "C"
