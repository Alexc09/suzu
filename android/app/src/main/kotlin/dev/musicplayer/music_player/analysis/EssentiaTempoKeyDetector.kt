package dev.musicplayer.music_player.analysis

import android.util.Log

/**
 * [TempoKeyDetector] backed by libtempokey.so: Essentia 2.1b6 RhythmExtractor2013(method="multifeature") and
 * KeyExtractor(profileType="edma"), after Essentia's 44.1 kHz resampling and the "middle 600 s" rule of the Mac
 * tagger, so results match the computer tagger's (tagger/tag.py).
 *
 * Thread-safe (each call has its own native state). Slow: about 3 s of CPU per 4-minute 44.1 kHz song on a
 * Galaxy S23 big core, so call it off the main thread. Native memory peaks at roughly 8 bytes per input sample
 * (a copy of the input + the 44.1 kHz copy) plus Essentia's working buffers (about 300 MB peak in total for a
 * 6-minute 48 kHz song in the test CLI). Returns null when the library is missing or fails.
 * Licence of the native code: AGPL-3.0 (Essentia); its source is in src/main/cpp/tempokey/.
 */
class EssentiaTempoKeyDetector : TempoKeyDetector {

    /** Saved with each song as tempo_key_version; bump when the output changes. */
    override val version: Int = 1

    override fun detect(monoSamples: FloatArray, count: Int, sampleRate: Int): TempoKey? {
        require(count in 0..monoSamples.size) { "count $count is outside the ${monoSamples.size} samples" }
        if (!loaded || count == 0 || sampleRate <= 0) return null
        val out = DoubleArray(3)
        val key = nativeDetect(monoSamples, count, sampleRate, out) ?: return null
        return TempoKey(bpm = out[0], bpmConfidence = out[1], key = key, keyStrength = out[2])
    }

    private companion object {
        // Loaded on the first detect(), not when the detector is constructed.
        val loaded: Boolean by lazy {
            try {
                System.loadLibrary("tempokey")
                true
            } catch (e: UnsatisfiedLinkError) {
                Log.w("EssentiaTempoKey", "libtempokey.so not available", e)
                false
            }
        }

        /**
         * Reads the first [count] of [samples]. out[0] = bpm, out[1] = bpm confidence, out[2] = key
         * strength; returns "Eb major" etc., or null on error.
         */
        @JvmStatic
        external fun nativeDetect(samples: FloatArray, count: Int, sampleRate: Int, out: DoubleArray): String?
    }
}
