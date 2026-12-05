package dev.musicplayer.music_player.playback

import androidx.media3.common.PlaybackParameters
import kotlin.math.pow

/** Turns the app's speed and pitch (in semitones) into Media3's [PlaybackParameters]. */
object SpeedAndPitch {
    private const val SEMITONES_PER_OCTAVE = 12.0
    private const val OCTAVE_FREQUENCY_RATIO = 2.0

    /**
     * Media3 pitch is a frequency ratio and independent of speed (Sonic time-stretching), so
     * a pitch change keeps the tempo. +12 semitones doubles the frequency.
     */
    fun toPlaybackParameters(speed: Double, pitchSemitones: Long): PlaybackParameters {
        require(speed > 0.0) { "Speed must be above 0, was $speed" }
        val pitchRatio = OCTAVE_FREQUENCY_RATIO.pow(pitchSemitones / SEMITONES_PER_OCTAVE)
        return PlaybackParameters(speed.toFloat(), pitchRatio.toFloat())
    }
}
