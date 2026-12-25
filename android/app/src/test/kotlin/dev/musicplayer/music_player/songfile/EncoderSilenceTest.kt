package dev.musicplayer.music_player.songfile

import kotlin.random.Random
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class EncoderSilenceTest {
    /** The test sound [late] frames later and changed a little, as an encoder and a decoder give it back. */
    private fun decoded(late: Int, channels: Int, gain: Float = 1f, noise: Float = 0f): ShortArray {
        val random = Random(2)
        val sound = EncoderSilence.testSound(channels)
        return ShortArray(sound.size + (late + 2_000) * channels) { i ->
            val sample = sound.getOrElse(i - late * channels) { 0f } * gain + (random.nextFloat() * 2 - 1) * noise
            (sample * 32_767).toInt().toShort()
        }
    }

    @Test
    fun `the silence in front is found to the frame`() {
        for (channels in 1..2) for (late in listOf(0, 1, 1_024, 1_600, 2_112, 4_096)) {
            assertEquals(late, EncoderSilence.framesInFront(decoded(late, channels), channels))
            assertEquals(late, EncoderSilence.framesInFront(decoded(late, channels, gain = -0.5f, noise = 0.05f), channels))
        }
    }

    @Test
    fun `sound without the test noise gives nothing`() {
        assertNull(EncoderSilence.framesInFront(ShortArray(40_000), 2))
        assertNull(EncoderSilence.framesInFront(ShortArray(0), 2))
        assertNull("too short", EncoderSilence.framesInFront(ShortArray(8_000), 1))
        assertNull("other noise", EncoderSilence.framesInFront(decoded(0, 1, gain = 0f, noise = 0.25f), 1))
        assertNull("too late", EncoderSilence.framesInFront(decoded(5_000, 1), 1))
    }
}
