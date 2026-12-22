package dev.musicplayer.music_player.analysis

import dev.musicplayer.music_player.sound.SongTempoStore

/** A song's tempo and key, as the computer's tagger saves them (Essentia). */
data class TempoKey(
    val bpm: Double,
    val bpmConfidence: Double,
    /** Key and scale, e.g. "Eb major" (Essentia KeyExtractor, profile "edma"). */
    val key: String,
    val keyStrength: Double,
) {
    /**
     * Whether any of it can be true. Essentia always gives a tempo and a key: 738 BPM and "A minor" for digital
     * silence, any tempo for the faint noise of an "empty" recording. Its key strength is exactly 0 when it heard no
     * pitch at all (25 to 3500 Hz). Sound without pitch (a hi-hat) still has a tempo; silence, where [loudnessLufs]
     * is null, has none. When only one of the two is wrong, the app leaves that one out as it saves the song
     * (lib/data/queries/unusable_tempo_keys.dart).
     */
    fun isUsable(loudnessLufs: Double?): Boolean =
        keyStrength > 0 || (loudnessLufs != null && SongTempoStore.isMusical(bpm))
}

/**
 * Works out BPM and key. [TempoKeyDetectors.create] gives the detector the job uses; the job saves
 * BPM and key, and fills them in for songs analysed with an older detector version.
 */
interface TempoKeyDetector {
    /**
     * Which detector made the values; saved with each song. 0 means there is no detector: nothing
     * is detected and no audio is kept for it. A higher version than a song's saved one makes the
     * job work the song out again (a fill-in pass, without redoing the style analysis).
     */
    val version: Int

    /**
     * The first [count] samples of [monoSamples] are the song (only its middle [MAX_SECONDS] for
     * longer songs) at the file's own [sampleRate]; the rest of the array is unused (passing the
     * count avoids trimming a copy of a 10-minute window). The detector resamples to 44.1 kHz
     * itself. Returns null when it can't tell.
     */
    fun detect(monoSamples: FloatArray, count: Int, sampleRate: Int): TempoKey?

    companion object {
        /** tag.py LONG_S: songs longer than this use their middle 10 minutes. */
        const val MAX_SECONDS = 600
    }
}

/** No BPM/key detector: BPM and key stay empty ("not known"). The default in [SongAnalyser]. */
object NoTempoKeyDetector : TempoKeyDetector {
    override val version = 0
    override fun detect(monoSamples: FloatArray, count: Int, sampleRate: Int): TempoKey? = null
}

/** The detector the app uses: Essentia, built from src/main/cpp/tempokey/. */
object TempoKeyDetectors {
    fun create(): TempoKeyDetector = EssentiaTempoKeyDetector()
}
