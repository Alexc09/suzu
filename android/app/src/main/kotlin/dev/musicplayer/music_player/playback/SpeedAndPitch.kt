package dev.musicplayer.music_player.playback

import androidx.media3.common.PlaybackParameters
import kotlin.math.abs
import kotlin.math.pow

/** Turns the app's speed and pitch (in semitones) into Media3's [PlaybackParameters]. */
object SpeedAndPitch {
    private const val SEMITONES_PER_OCTAVE = 12.0
    private const val OCTAVE_FREQUENCY_RATIO = 2.0

    /**
     * A pitch ratio this near the speed is a record pitch (Flutter sends 12 × log2(speed)), and
     * becomes the speed itself. Sonic skips its time-stretch only when speed / pitch is 1 within
     * 0.001% (`Sonic.processStreamInput`), and the float rounding of the ratio must not miss
     * that. No pitch step of 0.1 semitones comes this near a speed step.
     */
    private const val RECORD_PITCH_TOLERANCE = 1e-6

    /**
     * Media3 pitch is a frequency ratio and independent of speed (Sonic time-stretching), so
     * a pitch change keeps the tempo. +12 semitones doubles the frequency. A record pitch gives a
     * pitch exactly equal to the speed: Sonic then only resamples, like a record.
     */
    fun toPlaybackParameters(speed: Double, pitchSemitones: Double): PlaybackParameters {
        require(speed > 0.0) { "Speed must be above 0, was $speed" }
        val pitchRatio = OCTAVE_FREQUENCY_RATIO.pow(pitchSemitones / SEMITONES_PER_OCTAVE)
        val isRecord = abs(pitchRatio / speed - 1.0) < RECORD_PITCH_TOLERANCE
        return PlaybackParameters(speed.toFloat(), if (isRecord) speed.toFloat() else pitchRatio.toFloat())
    }
}
