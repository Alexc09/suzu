package dev.musicplayer.music_player.analysis

import kotlin.math.floor

/**
 * Essentia's `MonoLoader(resampleQuality=4)` resampler (libsamplerate SRC_LINEAR): straight-line
 * interpolation with no low-pass filter. The models were trained on, and the computer's tags were
 * made with, this aliased audio; a filtered resampler changed the top-3 styles on 11 of 20 songs
 * (music-lora research/on-phone-tagging/README.md).
 *
 * Two quirks are copied exactly: output sample n reads input position n·step − 1 (the converter
 * lags one input sample, positions below 0 read sample 0), and the ratio is kept as float32
 * (16000/48000 = 0.33333334), so positions drift slightly over a long song.
 *
 * It streams: [push] decoded chunks as they arrive. Without a [sink] the output is collected and
 * read with [output]; with one, it goes to the sink in small chunks and [finish] sends the rest, so
 * neither the full-rate song nor the 16 kHz one is ever held. The result is the same as
 * resampling the whole signal at once.
 */
class LinearResampler(
    inputRate: Int,
    private val outputRate: Int = OUTPUT_RATE,
    private val sink: FloatSink? = null,
) {
    private val step: Double
    private val passThrough = inputRate == outputRate
    private val out: FloatArrayBuilder?
    private val chunk = FloatArray(if (sink == null) 0 else SINK_CHUNK)
    private var chunkCount = 0

    /** Output samples made so far. */
    var outputCount = 0L
        private set

    // Input samples received so far, and the last two of earlier chunks (indexes received - 1 and
    // received - 2): the next output can read from two samples back.
    private var received = 0L
    private var lastSample = 0f
    private var secondLastSample = 0f
    private var firstSample = 0f
    private var nextOutput = 0L

    init {
        require(inputRate > 0) { "Sample rate must be positive, got $inputRate" }
        val ratio = (outputRate.toFloat() / inputRate.toFloat()).toDouble()
        step = 1.0 / ratio
        out = if (sink == null) FloatArrayBuilder(INITIAL_CAPACITY) else null
    }

    /** Adds the next [count] input samples from [samples]. */
    fun push(samples: FloatArray, count: Int = samples.size) {
        if (count == 0) return
        if (passThrough) {
            outputCount += count
            if (sink == null) out!!.addAll(samples, count) else sink.accept(samples, count)
            return
        }
        if (received == 0L) firstSample = samples[0]
        val chunkStart = received
        received += count
        while (true) {
            val n = nextOutput
            // Python's rule: emit while n·step ≤ received − 1, i.e. both neighbours are present.
            if (n.toDouble() * step > (received - 1).toDouble()) break
            val pos = n.toDouble() * step - 1.0
            val value = if (pos < 0.0) {
                firstSample.toDouble()
            } else {
                val i0 = floor(pos).toLong()
                val x0 = sampleAt(i0, chunkStart, samples).toDouble()
                val x1 = sampleAt(i0 + 1, chunkStart, samples).toDouble()
                (x1 - x0) * (pos - i0.toDouble()) + x0
            }
            emit(value.toFloat())
            nextOutput++
        }
        secondLastSample = if (count >= 2) samples[count - 2] else lastSample
        lastSample = samples[count - 1]
    }

    private fun emit(value: Float) {
        outputCount++
        if (sink == null) {
            out!!.add(value)
            return
        }
        chunk[chunkCount++] = value
        if (chunkCount == chunk.size) finish()
    }

    /** Sends what is left to the [sink]. Call after the last [push]. */
    fun finish() {
        if (sink != null && chunkCount > 0) sink.accept(chunk, chunkCount)
        chunkCount = 0
    }

    /** The resampled audio so far, without a [sink]; complete after the last [push]. */
    fun output(): FloatArray = checkNotNull(out) { "This resampler sends its output to a sink" }.toArray()

    /** Interpolation reaches at most two samples back into earlier chunks. */
    private fun sampleAt(index: Long, chunkStart: Long, chunk: FloatArray): Float =
        when (index) {
            chunkStart - 1 -> lastSample
            chunkStart - 2 -> secondLastSample
            else -> {
                check(index >= chunkStart) { "Resampler read $index, before the kept samples" }
                chunk[(index - chunkStart).toInt()]
            }
        }

    companion object {
        /** EffNet's input rate. */
        const val OUTPUT_RATE = 16_000
        private const val INITIAL_CAPACITY = 1 shl 20
        private const val SINK_CHUNK = 4096

        /**
         * How many samples resampling [inputFrames] samples from [inputRate] makes: the same rule
         * as [push] (output n exists while n·step ≤ inputFrames − 1).
         */
        fun outputCount(inputFrames: Long, inputRate: Int, outputRate: Int = OUTPUT_RATE): Long {
            if (inputFrames <= 0) return 0
            if (inputRate == outputRate) return inputFrames
            val step = 1.0 / (outputRate.toFloat() / inputRate.toFloat()).toDouble()
            var n = floor((inputFrames - 1).toDouble() / step).toLong()
            while (n.toDouble() * step > (inputFrames - 1).toDouble()) n--
            while ((n + 1).toDouble() * step <= (inputFrames - 1).toDouble()) n++
            return n + 1
        }

        /** Resamples a whole signal at once (tests and short clips). */
        fun resample(samples: FloatArray, inputRate: Int, outputRate: Int = OUTPUT_RATE): FloatArray {
            val resampler = LinearResampler(inputRate, outputRate)
            resampler.push(samples)
            return resampler.output()
        }
    }
}

/** Takes audio as it streams: [count] samples from the start of [samples], which may be reused after. */
fun interface FloatSink {
    fun accept(samples: FloatArray, count: Int)
}

/** A growable float list without boxing. */
internal class FloatArrayBuilder(initialCapacity: Int) {
    private var data = FloatArray(maxOf(initialCapacity, 1))
    var size = 0
        private set

    fun add(value: Float) {
        if (size == data.size) data = data.copyOf(data.size * 2)
        data[size++] = value
    }

    fun addAll(values: FloatArray, count: Int) {
        if (size + count > data.size) data = data.copyOf(maxOf(data.size * 2, size + count))
        System.arraycopy(values, 0, data, size, count)
        size += count
    }

    fun toArray(): FloatArray = data.copyOf(size)

    fun copyRange(from: Int, to: Int): FloatArray {
        require(to <= size) { "Range end $to is past the $size samples" }
        return data.copyOfRange(from, to)
    }

    /**
     * The samples without a copy when the builder is exactly full (a 10-minute 48 kHz window is
     * 115 MB, and a copy would not fit next to it in the app's heap). Don't add to the builder after.
     */
    fun takeArray(): FloatArray = if (size == data.size) data else data.copyOf(size)
}
