package dev.musicplayer.music_player.analysis.chords

import android.util.Log

/** Told how much of the beat tracking is done (0..1); returns false to stop it. Called from native code by name. */
fun interface BeatProgress {
    fun onProgress(done: Float): Boolean
}

/** Finds the beats and the key of the first [count] of [samples] (mono); null when it was stopped or failed. */
fun interface BeatFinder {
    fun find(samples: FloatArray, count: Int, sampleRate: Int, progress: BeatProgress): BeatsAndKey?
}

/**
 * The beats and key of libtempokey.so (Essentia), the same ones that the library analysis uses for BPM and key.
 * About a third of the work reports progress and can be stopped; the rest is one step.
 */
class EssentiaBeatFinder : BeatFinder {
    override fun find(samples: FloatArray, count: Int, sampleRate: Int, progress: BeatProgress): BeatsAndKey? {
        if (!loaded || count == 0) return null
        val key = arrayOfNulls<String>(1)
        val beats = nativeBeats(samples, count, sampleRate, progress, key) ?: return null
        return BeatsAndKey(DoubleArray(beats.size) { beats[it].toDouble() }, key[0])
    }

    private companion object {
        val loaded: Boolean by lazy {
            try {
                System.loadLibrary("tempokey")
                true
            } catch (e: UnsatisfiedLinkError) {
                Log.w("EssentiaBeatFinder", "libtempokey.so not available", e)
                false
            }
        }

        @JvmStatic
        external fun nativeBeats(samples: FloatArray, count: Int, sampleRate: Int, progress: BeatProgress, key: Array<String?>): FloatArray?
    }
}
