// JNI glue for dev.musicplayer.music_player.analysis.WhisperNative.
#include <jni.h>

#include <android/asset_manager.h>
#include <android/asset_manager_jni.h>
#include <android/log.h>

#include <exception>

#include "language_detector.h"
#include "whisper.h"
#if LOAD_CPU_VARIANTS
#include "ggml-backend.h"
#endif

namespace {

constexpr const char * TAG = "LanguageDetector";

#if LOAD_CPU_VARIANTS
// ggml's Android CPU backends, newest ARM generation first. ggml_backend_load returns null for a
// variant whose ggml_backend_score says this CPU lacks its features, so the first that loads wins.
constexpr const char * CPU_VARIANTS[] = {
    "libggml-cpu-android_armv9.2_2.so", "libggml-cpu-android_armv9.2_1.so", "libggml-cpu-android_armv9.0_1.so",
    "libggml-cpu-android_armv8.6_1.so", "libggml-cpu-android_armv8.2_2.so", "libggml-cpu-android_armv8.2_1.so",
    "libggml-cpu-android_armv8.0_1.so",
};

const char * loadCpuBackend() {
    static const char * loaded = nullptr;
    if (loaded != nullptr) return loaded;
    for (const char * variant : CPU_VARIANTS) {
        if (ggml_backend_load(variant) != nullptr) {
            loaded = variant;
            break;
        }
    }
    return loaded;
}
#endif

size_t assetRead(void * asset, void * output, size_t size) {
    const int read = AAsset_read(static_cast<AAsset *>(asset), output, size);
    return read > 0 ? static_cast<size_t>(read) : 0;
}

bool assetEof(void * asset) { return AAsset_getRemainingLength64(static_cast<AAsset *>(asset)) <= 0; }

void assetClose(void * asset) { AAsset_close(static_cast<AAsset *>(asset)); }

void logToAndroid(ggml_log_level level, const char * text, void *) {
    if (level >= GGML_LOG_LEVEL_WARN) __android_log_write(ANDROID_LOG_WARN, TAG, text);
}

}  // namespace

extern "C" JNIEXPORT jlong JNICALL
Java_dev_musicplayer_music_1player_analysis_WhisperNative_open(JNIEnv * env, jobject, jobject assets, jstring path) {
    whisper_log_set(logToAndroid, nullptr);
#if LOAD_CPU_VARIANTS
    const char * variant = loadCpuBackend();
    if (variant == nullptr) {
        __android_log_write(ANDROID_LOG_ERROR, TAG, "No ggml CPU backend loads on this phone");
        return 0;
    }
    __android_log_print(ANDROID_LOG_INFO, TAG, "CPU backend %s", variant);
#endif
    const char * assetPath = env->GetStringUTFChars(path, nullptr);
    AAsset * asset = AAssetManager_open(AAssetManager_fromJava(env, assets), assetPath, AASSET_MODE_STREAMING);
    env->ReleaseStringUTFChars(path, assetPath);
    if (asset == nullptr) return 0;
    whisper_model_loader loader{asset, assetRead, assetEof, assetClose};
    whisper_context_params params = whisper_context_default_params();
    params.use_gpu = false;
    try {
        // whisper_init_with_params_no_state closes the loader (the asset) itself.
        return reinterpret_cast<jlong>(new LanguageDetector(whisper_init_with_params_no_state(&loader, params)));
    } catch (const std::exception & e) {
        __android_log_write(ANDROID_LOG_ERROR, TAG, e.what());
        return 0;
    }
}

extern "C" JNIEXPORT jstring JNICALL
Java_dev_musicplayer_music_1player_analysis_WhisperNative_detect(
    JNIEnv * env, jobject, jlong handle, jfloatArray samples, jint threads, jfloatArray probabilityOut) {
    auto * detector = reinterpret_cast<LanguageDetector *>(handle);
    const jsize count = env->GetArrayLength(samples);
    jfloat * pcm = env->GetFloatArrayElements(samples, nullptr);
    LanguageGuess guess{"", 0.0f};
    const bool ok = detector->detect(pcm, count, threads, guess);
    env->ReleaseFloatArrayElements(samples, pcm, JNI_ABORT);
    if (!ok) return nullptr;
    env->SetFloatArrayRegion(probabilityOut, 0, 1, &guess.probability);
    return env->NewStringUTF(guess.code.c_str());
}

extern "C" JNIEXPORT void JNICALL
Java_dev_musicplayer_music_1player_analysis_WhisperNative_close(JNIEnv *, jobject, jlong handle) {
    delete reinterpret_cast<LanguageDetector *>(handle);
}
