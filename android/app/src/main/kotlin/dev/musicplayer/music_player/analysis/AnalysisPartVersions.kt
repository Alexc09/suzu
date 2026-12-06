package dev.musicplayer.music_player.analysis

import android.content.res.AssetManager

/**
 * The versions of the language, BPM/key and loudness detectors this build has (0 = none). Flutter compares
 * them with each song's saved versions to queue fill-ins, without loading any model.
 */
object AnalysisPartVersions {
    fun language(assets: AssetManager): Int =
        if (WhisperLanguageDetector.isBundled(assets)) WhisperLanguageDetector.VERSION else 0

    fun tempoKey(): Int = TempoKeyDetectors.create().version

    /** The loudness meter is plain Kotlin, so every build has it. */
    fun loudness(): Int = R128Loudness.VERSION
}
