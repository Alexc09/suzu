package dev.musicplayer.music_player.trim

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class WaveformPeaksTest {
    private fun WaveformPeaks.levelNumbers() = levels().map { it.toInt() and 0xFF }

    @Test
    fun eachBlockHoldsItsLoudestSampleOfAnyChannelScaledToTheLoudestBlock() {
        val peaks = WaveformPeaks(framesPerBlock = 2)
        // 6 stereo frames; the loudest sample is on the right channel of the second block.
        peaks.add(floatArrayOf(0.1f, 0f, -0.2f, 0f, 0.3f, 0f, 0.1f, -0.4f, 0.1f, 0f, 0f, 0f), 6, 2)
        assertEquals(listOf(128, 255, 64), peaks.levelNumbers())
    }

    @Test
    fun theUnfinishedLastBlockCountsAndChunksMayEndAnywhere() {
        val peaks = WaveformPeaks(framesPerBlock = 4)
        peaks.add(floatArrayOf(0.5f, 0.5f, 0.5f), 3, 1)
        peaks.add(floatArrayOf(1f, 0.2f), 2, 1)
        assertEquals(listOf(255, 51), peaks.levelNumbers())
    }

    @Test
    fun silenceGivesZerosAndNoSoundGivesNothing() {
        val silent = WaveformPeaks(framesPerBlock = 1).apply { add(FloatArray(2), 2, 1) }
        assertArrayEquals(byteArrayOf(0, 0), silent.levels())
        assertEquals(0, WaveformPeaks().levels().size)
    }

    @Test
    fun anHourAt44100HzIsAbout155000Blocks() {
        val peaks = WaveformPeaks()
        val second = FloatArray(44_100) { 0.5f }
        repeat(3600) { peaks.add(second, second.size, 1) }
        assertEquals(155_040, peaks.levels().size)
    }
}
