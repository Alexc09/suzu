package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.FloatSink
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * A clean resampler (Kaiser-windowed sinc, about 100 dB) for the chord models, which were trained on
 * well-filtered audio. The analysis' `LinearResampler` copies Essentia's unfiltered one on purpose, so it
 * does not fit here. Output sample n is exactly at input time n · [inputRate] / [outputRate]: no delay.
 *
 * It streams: [push] chunks as they arrive, then [finish]. [gain] multiplies every output sample.
 */
class SincResampler(
    private val inputRate: Int,
    private val outputRate: Int,
    private val gain: Double = 1.0,
    private val sink: FloatSink,
) {
    private val divisor = gcd(inputRate, outputRate)
    private val up = outputRate / divisor
    private val down = inputRate / divisor

    /** Input samples on each side of an output sample that the filter reads. */
    private val reach = ceil(ZERO_CROSSINGS * maxOf(1.0, inputRate.toDouble() / outputRate)).toInt()
    private val taps = 2 * reach
    private val filters: Array<FloatArray>? = if (inputRate == outputRate) null else Array(up) { filterFor(it) }

    // The input still needed. Its first sample has index `bufferStart` in the song; before the song is silence.
    private var buffer = FloatArray(taps + BUFFER_SAMPLES)
    private var bufferStart = -reach.toLong()
    private var buffered = reach
    private var received = 0L
    private var nextOutput = 0L
    private val chunk = FloatArray(OUTPUT_CHUNK)
    private var chunkCount = 0

    init {
        require(inputRate > 0 && outputRate > 0) { "Bad rates $inputRate, $outputRate" }
    }

    fun push(samples: FloatArray, count: Int = samples.size) {
        received += count
        if (filters == null) {
            passThrough(samples, count)
            return
        }
        append(samples, count)
        run(Long.MAX_VALUE)
    }

    /** Sends the last samples; the output is as long as the input, in time. Call once, after the last [push]. */
    fun finish() {
        if (filters != null) {
            val total = (received * up + down - 1) / down
            append(FloatArray(taps), taps)
            run(total)
        }
        flush()
    }

    private fun passThrough(samples: FloatArray, count: Int) {
        for (i in 0 until count) emit((samples[i] * gain).toFloat())
    }

    private fun append(samples: FloatArray, count: Int) {
        if (buffered + count > buffer.size) buffer = buffer.copyOf(buffered + count + BUFFER_SAMPLES)
        System.arraycopy(samples, 0, buffer, buffered, count)
        buffered += count
    }

    private fun run(outputEnd: Long) {
        val bank = filters!!
        while (nextOutput < outputEnd) {
            val position = nextOutput * down
            val centre = position / up
            val first = (centre - reach + 1 - bufferStart).toInt()
            if (first + taps > buffered) break
            val filter = bank[(position % up).toInt()]
            var sum = 0f
            for (i in 0 until taps) sum += filter[i] * buffer[first + i]
            emit(sum)
            nextOutput++
        }
        // Keep what the next output reads.
        val keepFrom = (nextOutput * down / up - reach + 1 - bufferStart).coerceIn(0L, buffered.toLong()).toInt()
        System.arraycopy(buffer, keepFrom, buffer, 0, buffered - keepFrom)
        buffered -= keepFrom
        bufferStart += keepFrom
    }

    private fun emit(value: Float) {
        chunk[chunkCount++] = value
        if (chunkCount == chunk.size) flush()
    }

    private fun flush() {
        if (chunkCount > 0) sink.accept(chunk, chunkCount)
        chunkCount = 0
    }

    /** The filter for output samples that lie [phase] / [up] after an input sample; its values add up to [gain]. */
    private fun filterFor(phase: Int): FloatArray {
        val cutoff = CUTOFF * minOf(1.0, outputRate.toDouble() / inputRate)
        val values = DoubleArray(taps) { i ->
            val x = (i - reach + 1) - phase.toDouble() / up
            val edge = x / reach
            if (abs(edge) >= 1) 0.0 else sinc(cutoff * x) * bessel(KAISER_BETA * sqrt(1 - edge * edge))
        }
        val scale = gain / values.sum()
        return FloatArray(taps) { (values[it] * scale).toFloat() }
    }

    private companion object {
        /** Filter length in zero crossings of the lower rate, on each side. */
        const val ZERO_CROSSINGS = 64

        /** The middle of the filter's slope, as a part of the lower rate's highest frequency. */
        const val CUTOFF = 0.95

        /** 100 dB down outside the band. */
        const val KAISER_BETA = 10.06
        const val OUTPUT_CHUNK = 4096
        const val BUFFER_SAMPLES = 8192

        fun gcd(a: Int, b: Int): Int = if (b == 0) a else gcd(b, a % b)

        fun sinc(x: Double): Double = if (abs(x) < 1e-12) 1.0 else sin(PI * x) / (PI * x)

        /** The modified Bessel function I0 (series), for the Kaiser window. */
        fun bessel(x: Double): Double {
            var sum = 1.0
            var term = 1.0
            var k = 1
            while (term > 1e-12 * sum) {
                term *= (x / (2 * k)) * (x / (2 * k))
                sum += term
                k++
            }
            return sum
        }
    }
}
