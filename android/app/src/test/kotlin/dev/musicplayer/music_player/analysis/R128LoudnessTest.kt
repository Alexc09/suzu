package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.log10
import kotlin.math.pow
import kotlin.math.sin

/**
 * Expected values come from EBU Tech 3341 (1 kHz sine tests, ±0.1 LU) and from the gate rules
 * worked out by hand in each test, not from the meter itself.
 */
class R128LoudnessTest {

    /** One part of a test signal: [seconds] of a 1 kHz sine whose peak is [dbfs] in every channel. */
    private data class Part(val seconds: Double, val dbfs: Double?)

    private fun measure(parts: List<Part>, sampleRate: Int = 48_000, channels: Int = 2, chunkFrames: Int = 4096): Double? {
        val meter = R128Loudness(sampleRate, channels)
        val chunk = FloatArray(chunkFrames * channels)
        var n = 0L
        for (part in parts) {
            val amplitude = part.dbfs?.let { 10.0.pow(it / 20.0) } ?: 0.0
            var left = (part.seconds * sampleRate).toLong()
            while (left > 0) {
                val frames = minOf(left, chunkFrames.toLong()).toInt()
                for (f in 0 until frames) {
                    val value = (amplitude * sin(2 * PI * 1000.0 * (n + f) / sampleRate)).toFloat()
                    for (c in 0 until channels) chunk[f * channels + c] = value
                }
                meter.push(chunk, frames)
                n += frames
                left -= frames
            }
        }
        return meter.integratedLufs()
    }

    @Test
    fun theFiltersAt48kHzMatchTheBs1770Table() {
        val (shelfB, shelfA) = R128Loudness.highShelf(48_000)
        assertArrayEquals(doubleArrayOf(1.53512485958697, -2.69169618940638, 1.19839281085285), shelfB, 1e-9)
        assertArrayEquals(doubleArrayOf(1.0, -1.69065929318241, 0.73248077421585), shelfA, 1e-9)
        val (passB, passA) = R128Loudness.highPass(48_000)
        assertArrayEquals(doubleArrayOf(1.0, -2.0, 1.0), passB, 0.0)
        assertArrayEquals(doubleArrayOf(1.0, -1.99004745483398, 0.99007225036621), passA, 1e-9)
    }

    @Test
    fun stereoSineAtMinus23DbfsIsMinus23Lufs() {
        // Tech 3341 test 1.
        assertEquals(-23.0, measure(listOf(Part(20.0, -23.0)))!!, 0.1)
    }

    @Test
    fun stereoSineAtMinus33DbfsIsMinus33Lufs() {
        // Tech 3341 test 2.
        assertEquals(-33.0, measure(listOf(Part(20.0, -33.0)))!!, 0.1)
    }

    @Test
    fun monoSineCountsOneChannel() {
        // One channel has half the power of two: −23 − 10·log10(2) ≈ −26.0.
        val expected = -23.0 - 10 * log10(2.0)
        assertEquals(expected, measure(listOf(Part(20.0, -23.0)), channels = 1)!!, 0.1)
    }

    @Test
    fun quietPartsBelowTheRelativeGateAreLeftOut() {
        // Tech 3341 test 3: 10 s at −36, 60 s at −23, 10 s at −36. The mean energy is
        // (60 + 20·10^−1.3)/80 of the −23 part's, so the relative gate sits at
        // −23 + 10·log10(0.7625) − 10 ≈ −34.2 LUFS: the −36 blocks fall below it and only −23 counts.
        val parts = listOf(Part(10.0, -36.0), Part(60.0, -23.0), Part(10.0, -36.0))
        assertEquals(-23.0, measure(parts)!!, 0.1)
    }

    @Test
    fun quietPartsAboveTheRelativeGateCount() {
        // 20 s each at −36, −23, −36: the mean energy is (1 + 2·10^−1.3)/3 of the −23 part's, so the
        // gate sits near −37.4 LUFS. The −36 blocks pass it and the result is that mean, ≈ −27.4.
        val expected = -23.0 + 10 * log10((1 + 2 * 10.0.pow(-1.3)) / 3)
        val parts = listOf(Part(20.0, -36.0), Part(20.0, -23.0), Part(20.0, -36.0))
        assertEquals(expected, measure(parts)!!, 0.1)
    }

    @Test
    fun partsBelowTheAbsoluteGateAreLeftOut() {
        // Tech 3341 test 4: −72 (below the −70 gate), −36, −23, −36, −72.
        val parts = listOf(Part(10.0, -72.0), Part(10.0, -36.0), Part(60.0, -23.0), Part(10.0, -36.0), Part(10.0, -72.0))
        assertEquals(-23.0, measure(parts)!!, 0.1)
    }

    @Test
    fun theSampleRateDoesNotChangeTheResult() {
        val at44 = measure(listOf(Part(20.0, -23.0)), sampleRate = 44_100)!!
        val at48 = measure(listOf(Part(20.0, -23.0)), sampleRate = 48_000)!!
        assertEquals(at48, at44, 0.1)
        assertEquals(-23.0, at44, 0.1)
    }

    @Test
    fun theChunkSizeDoesNotChangeTheResult() {
        val small = measure(listOf(Part(5.0, -23.0)), chunkFrames = 1000)!!
        val large = measure(listOf(Part(5.0, -23.0)), chunkFrames = 7777)!!
        assertEquals(small, large, 1e-9)
    }

    @Test
    fun silenceHasNoLoudness() {
        assertNull(measure(listOf(Part(10.0, null))))
        assertNull(measure(listOf(Part(10.0, -80.0))))
    }

    @Test
    fun aSongShorterThanOneBlockHasNoLoudness() {
        assertNull(measure(listOf(Part(0.3, -23.0))))
        assertTrue(measure(listOf(Part(0.5, -23.0))) != null)
    }

    @Test
    fun nanSamplesGiveNoLoudnessInsteadOfNan() {
        val meter = R128Loudness(48_000, 2)
        meter.push(FloatArray(2 * 48_000) { if (it == 1000) Float.NaN else 0.1f }, 48_000)
        assertNull(meter.integratedLufs())
    }

    @Test
    fun theLfeChannelIsLeftOutAndSurroundsWeighMore() {
        assertArrayEquals(doubleArrayOf(1.0, 1.0, 1.0, 0.0, 1.41, 1.41), R128Loudness.channelWeights(6), 0.0)
        assertArrayEquals(doubleArrayOf(1.0, 1.0, 1.0, 1.41, 1.41), R128Loudness.channelWeights(5), 0.0)
        assertArrayEquals(doubleArrayOf(1.0, 1.0), R128Loudness.channelWeights(2), 0.0)
    }

    @Test
    fun aBrokenMeasurementHasNoLoudness() {
        val meter = R128Loudness(48_000, 2)
        meter.push(FloatArray(2 * 48_000) { 0.1f }, 48_000)
        meter.markBroken()
        assertNull(meter.integratedLufs())
    }

    /** Not a check: prints the meter's CPU time for a 4-minute 44.1 kHz stereo song on this JVM. */
    @Test
    fun cpuTimeForAFourMinuteSong() {
        val rate = 44_100
        val frames = 4 * 60 * rate
        val chunkFrames = 4096
        val chunk = FloatArray(chunkFrames * 2) { (sin(it * 0.01) * 0.3).toFloat() }
        repeat(2) { run ->
            val meter = R128Loudness(rate, 2)
            val start = System.nanoTime()
            var left = frames
            while (left > 0) {
                val n = minOf(left, chunkFrames)
                meter.push(chunk, n)
                left -= n
            }
            val lufs = meter.integratedLufs()
            val ms = (System.nanoTime() - start) / 1_000_000
            println("R128 on a 4-minute 44.1 kHz stereo song, run ${run + 1}: $ms ms ($lufs LUFS)")
            assertTrue(lufs!!.isFinite())
        }
    }
}
