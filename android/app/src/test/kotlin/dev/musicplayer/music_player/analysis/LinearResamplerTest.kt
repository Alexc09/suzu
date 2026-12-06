package dev.musicplayer.music_player.analysis

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class LinearResamplerTest {
    private val signal = ReferenceArrays.row("signal_44100.txt")
    private val expected = ReferenceArrays.row("resampled_16000.txt")

    @Test
    fun matchesTheReferenceFrontEnd() {
        val out = LinearResampler.resample(signal, 44_100)
        assertEquals(expected.size, out.size)
        assertArrayEquals(expected, out, 1e-7f)
    }

    @Test
    fun chunkedInputGivesTheSameOutputAsOneBlock() {
        val resampler = LinearResampler(44_100)
        var start = 0
        for (size in generateSequence(1) { it * 3 + 1 }) {
            if (start >= signal.size) break
            val count = minOf(size, signal.size - start)
            val chunk = FloatArray(count + 5) // larger than count, like a reused decode buffer
            signal.copyInto(chunk, 0, start, start + count)
            resampler.push(chunk, count)
            start += count
        }
        assertArrayEquals(expected, resampler.output(), 0f)
    }

    @Test
    fun keepsEssentiasFloat32RatioOverFiveMinutesAt48k() {
        // A saw x[i] = i mod 1000 makes each output equal its read position (mod 1000). With the
        // exact ratio 1/3 the last value would be 996.0; Essentia's float32 ratio drifts to 995.57.
        val samples = 48_000 * 300
        val saw = FloatArray(samples) { (it % 1000).toFloat() }
        val out = LinearResampler.resample(saw, 48_000)
        assertEquals(4_800_000, out.size)
        assertEquals(1.9999998807907104f, out[1], 0f)
        assertEquals(699.8896484375f, out[1_234_567], 1e-3f)
        assertEquals(1.7317789793014526f, out[3_000_001], 1e-3f)
        assertEquals(995.5708618164062f, out[4_799_999], 1e-3f)
    }

    @Test
    fun firstOutputReadsTheFirstSample() {
        val out = LinearResampler.resample(floatArrayOf(0.5f, 1f, 1f, 1f, 1f, 1f, 1f, 1f), 32_000)
        assertEquals(0.5f, out[0], 0f)
    }

    @Test
    fun sixteenKilohertzInputIsUnchanged() {
        val input = floatArrayOf(0.1f, -0.2f, 0.3f)
        assertArrayEquals(input, LinearResampler.resample(input, 16_000), 0f)
    }

    @Test
    fun aSinkGetsTheSameOutputInChunksAndTheCountIsKnownAhead() {
        val random = java.util.Random(7)
        for (rate in listOf(8_000, 16_000, 22_050, 44_100, 48_000, 96_000)) {
            for (length in listOf(1, 2, 3, 4_999, 123_457)) {
                val input = FloatArray(length) { random.nextFloat() * 2 - 1 }
                val whole = LinearResampler.resample(input, rate)
                val streamed = FloatArrayBuilder(1)
                val resampler = LinearResampler(rate, sink = FloatSink { samples, count -> streamed.addAll(samples, count) })
                var start = 0
                while (start < length) {
                    val count = minOf(1 + random.nextInt(5_000), length - start)
                    resampler.push(input.copyOfRange(start, start + count), count)
                    start += count
                }
                resampler.finish()
                assertArrayEquals("rate $rate length $length", whole, streamed.toArray(), 0f)
                assertEquals(whole.size.toLong(), resampler.outputCount)
                assertEquals("rate $rate length $length", whole.size.toLong(), LinearResampler.outputCount(length.toLong(), rate))
            }
        }
    }
}
