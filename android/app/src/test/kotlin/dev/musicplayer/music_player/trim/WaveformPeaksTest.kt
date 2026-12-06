package dev.musicplayer.music_player.trim

import org.junit.Assert.assertArrayEquals
import org.junit.Test

class WaveformPeaksTest {
    @Test
    fun eachSliceHoldsItsLoudestSampleOfAnyChannel() {
        val peaks = WaveformPeaks(framesPerBlock = 2)
        // 8 stereo frames: the left channel gets louder, one right sample is the loudest of slice 2.
        val samples = floatArrayOf(0.1f, 0f, -0.2f, 0f, 0.3f, 0f, 0.1f, -0.9f, 0.5f, 0f, 0.5f, 0f, -0.7f, 0f, 0.2f, 0f)
        peaks.add(samples, 8, 2)
        assertArrayEquals(doubleArrayOf(0.2, 0.9, 0.5, 0.7), peaks.bins(4), 1e-6)
        assertArrayEquals(doubleArrayOf(0.9, 0.7), peaks.bins(2), 1e-6)
    }

    @Test
    fun moreSlicesThanBlocksRepeatTheBlocksAndSilenceGivesZeros() {
        val peaks = WaveformPeaks(framesPerBlock = 4)
        peaks.add(floatArrayOf(0.5f, 0.5f, 0.5f), 3, 1)
        assertArrayEquals(doubleArrayOf(0.5, 0.5, 0.5), peaks.bins(3), 1e-6)
        assertArrayEquals(doubleArrayOf(0.0, 0.0), WaveformPeaks().bins(2), 0.0)
    }

    @Test
    fun aClippedSampleCountsAsFullScale() {
        val peaks = WaveformPeaks(framesPerBlock = 1)
        peaks.add(floatArrayOf(1.4f), 1, 1)
        assertArrayEquals(doubleArrayOf(1.0), peaks.bins(1), 0.0)
    }
}
