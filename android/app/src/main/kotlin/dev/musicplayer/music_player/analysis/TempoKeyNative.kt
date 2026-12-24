package dev.musicplayer.music_player.analysis

import android.util.Log
import dev.musicplayer.music_player.analysis.chords.BeatProgress

/**
 * The native functions for a sound that comes block by block. A sound is a handle: open, push..., then detect and
 * beats, then free, once. One thread at a time for each sound, and no call with a handle that was freed: that ends
 * the app. [EssentiaSound] keeps to these rules; nothing else calls them.
 */
interface SoundCalls {
    /** A new sound with room for [expectedSamples]; 0 when there is no memory for it. */
    fun open(sampleRate: Int, expectedSamples: Long): Long

    /** Adds [count] of [samples] from [from] on. False when they did not fit: the sound can then only be freed. */
    fun push(sound: Long, samples: FloatArray, from: Int, count: Int): Boolean

    /** Puts BPM, its confidence and the key strength into [out]; returns the key ("Eb major"), or null when it failed. */
    fun detect(sound: Long, out: DoubleArray): String?

    /** The beats in seconds, with the key in [key]; null when [progress] stopped it or it failed. */
    fun beats(sound: Long, progress: BeatProgress, key: Array<String?>): FloatArray?

    fun free(sound: Long)
}

/** libtempokey.so (Essentia, AGPL-3.0; its source is in src/main/cpp/tempokey/). */
object TempoKeyNative : SoundCalls {
    private val isLoaded: Boolean by lazy {
        try {
            System.loadLibrary("tempokey")
            true
        } catch (e: UnsatisfiedLinkError) {
            Log.w("TempoKeyNative", "libtempokey.so not available", e)
            false
        }
    }

    /** Loads the library at the first call; null on a phone where it can't be loaded. */
    fun ifAvailable(): SoundCalls? = takeIf { isLoaded }

    external override fun open(sampleRate: Int, expectedSamples: Long): Long
    external override fun push(sound: Long, samples: FloatArray, from: Int, count: Int): Boolean
    external override fun detect(sound: Long, out: DoubleArray): String?
    external override fun beats(sound: Long, progress: BeatProgress, key: Array<String?>): FloatArray?
    external override fun free(sound: Long)
}
