package dev.musicplayer.music_player.analysis

import android.content.res.AssetManager

/**
 * The versions of the language and BPM/key detectors this build has (0 = none). Flutter compares
 * them with each song's saved versions to queue fill-ins, without loading any model.
 */
object AnalysisPartVersions {
    fun language(assets: AssetManager): Int =
        if (WhisperLanguageDetector.isBundled(assets)) WhisperLanguageDetector.VERSION else 0

    fun tempoKey(): Int = TempoKeyDetectors.create().version
}
