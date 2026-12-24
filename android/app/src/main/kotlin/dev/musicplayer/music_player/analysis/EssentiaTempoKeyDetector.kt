package dev.musicplayer.music_player.analysis

/**
 * [TempoKeyDetector] backed by libtempokey.so: Essentia 2.1b6 RhythmExtractor2013(method="multifeature") and
 * KeyExtractor(profileType="edma") on the sound that Essentia resampled to 44.1 kHz, so results match the computer
 * tagger's. The song is cut to its middle 600 s before ([MiddleWindow]).
 *
 * Several sounds can be used at once. Slow: about 3 s of CPU per 4-minute 44.1 kHz song on a Galaxy S23 big core, so
 * call it off the main thread. The sound itself is held in native memory ([EssentiaSound]), and Essentia's working
 * buffers come on top of it. The answer is null when the library is missing or fails.
 * Licence of the native code: AGPL-3.0 (Essentia); its source is in src/main/cpp/tempokey/.
 */
class EssentiaTempoKeyDetector(private val library: () -> SoundCalls? = TempoKeyNative::ifAvailable) : TempoKeyDetector {

    /** Saved with each song as tempo_key_version; bump when the output changes. */
    override val version: Int = 1

    // The library is loaded with the first sound, not when the detector is constructed.
    override fun openSound(sampleRate: Int, expectedFrames: Long): TempoKeySound =
        library()?.let { EssentiaSound(it, sampleRate, expectedFrames) } ?: NoSound
}
