package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.EssentiaSound
import dev.musicplayer.music_player.analysis.NoSound
import dev.musicplayer.music_player.analysis.SongSound
import dev.musicplayer.music_player.analysis.SoundCalls
import dev.musicplayer.music_player.analysis.TempoKeyNative

/** Told how much of the beat tracking is done (0..1); returns false to stop it. Called from native code by name. */
fun interface BeatProgress {
    fun onProgress(done: Float): Boolean
}

/** A sound whose beats can be found once all of it is pushed. */
interface BeatSound : SongSound {
    /** The beats and the key; null when it was stopped or failed. */
    fun beats(progress: BeatProgress): BeatsAndKey?
}

/** Finds the beats and the key of a sound that comes block by block. */
fun interface BeatFinder {
    /** A new sound of about [expectedFrames] (mono), to be closed by the caller. */
    fun openSound(sampleRate: Int, expectedFrames: Long): BeatSound
}

/**
 * The beats and key of libtempokey.so (Essentia), the same ones that the library analysis uses for BPM and key.
 * About a third of the work reports progress and can be stopped; the rest is one step.
 */
class EssentiaBeatFinder(private val library: () -> SoundCalls? = TempoKeyNative::ifAvailable) : BeatFinder {
    override fun openSound(sampleRate: Int, expectedFrames: Long): BeatSound =
        library()?.let { EssentiaSound(it, sampleRate, expectedFrames) } ?: NoSound
}
