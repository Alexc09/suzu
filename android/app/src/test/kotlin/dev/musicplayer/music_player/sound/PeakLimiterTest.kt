package dev.musicplayer.music_player.sound

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.abs
import kotlin.random.Random

class PeakLimiterTest {
    @Test
    fun `no sample ever passes the ceiling, whatever comes in`() {
        val random = Random(7)
        listOf(44_100 to 2, 48_000 to 1, 96_000 to 6).forEach { (rate, channels) ->
            val limiter = PeakLimiter(rate, channels)
            val input = DoubleArray(channels)
            val output = DoubleArray(channels)
            var loudest = 0.0
            var outputCount = 0
            repeat(rate * 2) { frame ->
                // Bursts up to +24 dB over full scale, silence, single spikes and steady loud parts.
                val level = when ((frame / 4000) % 4) {
                    0 -> 16.0 * random.nextDouble()
                    1 -> 0.0
                    2 -> if (random.nextInt(500) == 0) 16.0 else 0.3
                    else -> 3.0
                }
                for (c in 0 until channels) input[c] = level * (random.nextDouble() * 2 - 1)
                if (limiter.process(input, output)) {
                    outputCount++
                    for (c in 0 until channels) loudest = maxOf(loudest, abs(output[c]))
                }
            }
            assertTrue("loudest $loudest at $rate Hz", loudest <= 1.0)
            assertTrue("the limiter turned peaks down, not to silence", loudest > 0.9)
            assertEquals(rate * 2 - limiter.delayFrames, outputCount)
        }
    }

    @Test
    fun `sound under the ceiling comes out unchanged, two milliseconds late`() {
        val limiter = PeakLimiter(48_000, 1)
        assertEquals(96, limiter.delayFrames)
        val input = DoubleArray(1000) { Random(1).nextDouble() * 1.9 - 0.95 }
        val outputs = ArrayList<Double>()
        val output = DoubleArray(1)
        input.forEach { if (limiter.process(doubleArrayOf(it), output)) outputs.add(output[0]) }
        repeat(limiter.delayFrames) { if (limiter.process(doubleArrayOf(0.0), output)) outputs.add(output[0]) }
        assertEquals(input.toList(), outputs)
    }

    @Test
    fun `gain comes back after a peak`() {
        val limiter = PeakLimiter(48_000, 1)
        val output = DoubleArray(1)
        limiter.process(doubleArrayOf(4.0), output)
        var last = 0.0
        repeat(48_000) { if (limiter.process(doubleArrayOf(0.5), output)) last = output[0] }
        assertEquals(0.5, last, 1e-3) // a second later, 10 release times: back to full gain
    }
}
