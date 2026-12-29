package dev.musicplayer.music_player.playback

import androidx.annotation.OptIn
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.DefaultAudioSink
import androidx.media3.exoplayer.audio.SilenceSkippingAudioProcessor
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test
import kotlin.math.ln

class SpeedAndPitchTest {
    @Test
    fun normalIsOneAndOne() {
        val parameters = SpeedAndPitch.toPlaybackParameters(1.0, 0.0)
        assertEquals(1f, parameters.speed, 0f)
        assertEquals(1f, parameters.pitch, 0f)
    }

    @Test
    fun speedPassesThroughAndPitchStaysNormal() {
        val parameters = SpeedAndPitch.toPlaybackParameters(1.25, 0.0)
        assertEquals(1.25f, parameters.speed, 0f)
        assertEquals(1f, parameters.pitch, 0f)
    }

    @Test
    fun semitonesBecomeAFrequencyRatioWithoutChangingSpeed() {
        assertEquals(1.059463f, SpeedAndPitch.toPlaybackParameters(1.0, 1.0).pitch, 1e-5f)
        assertEquals(1.414214f, SpeedAndPitch.toPlaybackParameters(1.0, 6.0).pitch, 1e-5f)
        assertEquals(0.707107f, SpeedAndPitch.toPlaybackParameters(1.0, -6.0).pitch, 1e-5f)
        assertEquals(1f, SpeedAndPitch.toPlaybackParameters(1.0, 6.0).speed, 0f)
    }

    @Test
    fun aRecordPitchIsExactlyTheSpeed() {
        for (speed in RECORD_SPEEDS) {
            val parameters = SpeedAndPitch.toPlaybackParameters(speed, recordPitchOf(speed))
            assertEquals("$speed", parameters.speed, parameters.pitch, 0f)
        }
    }

    @Test
    fun aRecordPitchSavedAsAFloatIsStillTheSpeed() {
        // SpeedAndPitchStore keeps the pitch as a float, for a service that starts alone.
        for (speed in RECORD_SPEEDS) {
            val saved = recordPitchOf(speed).toFloat().toDouble()
            val parameters = SpeedAndPitch.toPlaybackParameters(speed, saved)
            assertEquals("$speed", parameters.speed, parameters.pitch, 0f)
        }
    }

    @Test
    fun theNearestWholeSemitoneStaysItsOwnRatio() {
        // Slowed + reverb before the record pitch: 0.85× and −3 st time-stretch a little.
        val parameters = SpeedAndPitch.toPlaybackParameters(0.85, -3.0)
        assertNotEquals(parameters.speed, parameters.pitch)
        assertEquals(0.840896f, parameters.pitch, 1e-5f)
    }

    @Test
    fun aTenthOfASemitoneIsHeardAndNeverTakenForARecordPitch() {
        assertEquals(1.017480f, SpeedAndPitch.toPlaybackParameters(1.0, 0.3).pitch, 1e-5f)
        for (speedStep in 10..40) {
            for (tenths in -60..60) {
                val speed = speedStep / 20.0
                if (tenths == 0 && speedStep == 20) continue
                val parameters = SpeedAndPitch.toPlaybackParameters(speed, tenths / 10.0)
                assertNotEquals("$speed at $tenths tenths", parameters.speed, parameters.pitch)
            }
        }
    }

    /** What Media3's own chain (ours too, SoundAudioProcessorChain) gives Sonic. */
    @OptIn(UnstableApi::class)
    @Test
    fun sonicGetsEqualSpeedAndPitchSoItSkipsTheTimeStretch() {
        for (speed in RECORD_SPEEDS) {
            val sonic = SonicAudioProcessor()
            val chain = DefaultAudioSink.DefaultAudioProcessorChain(emptyArray(), SilenceSkippingAudioProcessor(), sonic)
            chain.applyPlaybackParameters(SpeedAndPitch.toPlaybackParameters(speed, recordPitchOf(speed)))
            val sonicSpeed = floatField(sonic, "speed")
            val sonicPitch = floatField(sonic, "pitch")
            assertEquals("$speed", sonicSpeed, sonicPitch, 0f)
            // Sonic.processStreamInput time-stretches when speed / pitch is outside 1 ± 0.001%.
            val stretch = (sonicSpeed / sonicPitch).toDouble()
            assertEquals("$speed", 1.0, stretch, 0.0)
        }
    }

    @Test(expected = IllegalArgumentException::class)
    fun zeroSpeedIsRejected() {
        SpeedAndPitch.toPlaybackParameters(0.0, 0.0)
    }

    private companion object {
        /** Slowed + reverb, Nightcore, Vaporwave. */
        val RECORD_SPEEDS = listOf(0.85, 1.25, 0.75)

        /** As Flutter's SpeedPitch.recordPitchOf: 12 × log2(speed). */
        fun recordPitchOf(speed: Double) = 12 * ln(speed) / ln(2.0)

        fun floatField(target: Any, name: String): Float =
            target.javaClass.getDeclaredField(name).apply { isAccessible = true }.getFloat(target)
    }
}
