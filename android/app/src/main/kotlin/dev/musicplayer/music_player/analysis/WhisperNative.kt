package dev.musicplayer.music_player.analysis

import android.content.res.AssetManager

/** The whisper.cpp JNI library (src/main/cpp). Names must match language_detector_jni.cpp. */
internal object WhisperNative {
    init {
        System.loadLibrary("language_detector")
    }

    /** Loads the model from the app's assets; 0 when it fails. */
    external fun open(assets: AssetManager, assetPath: String): Long

    /** The most likely language code, with its probability in [probabilityOut][0]; null on failure. */
    external fun detect(handle: Long, samples16k: FloatArray, threads: Int, probabilityOut: FloatArray): String?

    external fun close(handle: Long)
}
