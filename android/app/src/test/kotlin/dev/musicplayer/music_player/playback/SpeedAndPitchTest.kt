package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Test

class SpeedAndPitchTest {
    @Test
    fun normalIsOneAndOne() {
        val parameters = SpeedAndPitch.toPlaybackParameters(1.0, 0)
        assertEquals(1f, parameters.speed, 0f)
        assertEquals(1f, parameters.pitch, 0f)
    }

    @Test
    fun speedPassesThroughAndPitchStaysNormal() {
        val parameters = SpeedAndPitch.toPlaybackParameters(1.25, 0)
        assertEquals(1.25f, parameters.speed, 0f)
        assertEquals(1f, parameters.pitch, 0f)
    }

    @Test
    fun semitonesBecomeAFrequencyRatioWithoutChangingSpeed() {
        assertEquals(1.059463f, SpeedAndPitch.toPlaybackParameters(1.0, 1).pitch, 1e-5f)
        assertEquals(1.414214f, SpeedAndPitch.toPlaybackParameters(1.0, 6).pitch, 1e-5f)
        assertEquals(0.707107f, SpeedAndPitch.toPlaybackParameters(1.0, -6).pitch, 1e-5f)
        assertEquals(1f, SpeedAndPitch.toPlaybackParameters(1.0, 6).speed, 0f)
    }

    @Test(expected = IllegalArgumentException::class)
    fun zeroSpeedIsRejected() {
        SpeedAndPitch.toPlaybackParameters(0.0, 0)
    }
}
