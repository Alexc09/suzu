package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.FloatSink
import dev.musicplayer.music_player.analysis.RealFft
import kotlin.math.PI
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.hypot
import kotlin.math.log2
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/** Takes one octave of one frame: [count] magnitudes from the start of [values] (reused) for the bins from [firstBin]. */
fun interface ConstantQSink {
    fun accept(frame: Int, firstBin: Int, values: FloatArray, count: Int)
}

/**
 * The magnitudes of librosa's constant-Q transform (`librosa.cqt` 1.0 with its default settings and tuning 0),
 * from C1 up. Each octave below the top one is computed on sound at half the rate of the octave above it.
 * librosa is under the ISC licence; its notice is in LICENCES.md next to this file.
 *
 * It streams, so a song's length costs no memory here: [push] the sound, [finish], then [frameCount]
 * frames are complete. Frame i is centred on sample i · [hop]. An octave's frames come in order, the
 * octaves of one frame at different times.
 */
class ConstantQ(
    sampleRate: Int,
    hop: Int,
    octaves: Int,
    private val binsPerOctave: Int,
    private val sink: ConstantQSink,
) {
    private var samplesIn = 0L
    private val hop = hop
    private val input: FloatSink
    private val finishAll: () -> Unit
    private val parts = ArrayList<OctaveTransform>()

    init {
        val bins = octaves * binsPerOctave
        val step = 2.0.pow(2.0 / binsPerOctave)
        val quality = (step + 1) / (step - 1) // librosa's 1 / alpha
        val frequencies = DoubleArray(bins) { C1_HZ * 2.0.pow(it.toDouble() / binsPerOctave) }

        // As librosa: halve the rate first while the highest bin stays far enough below the new limit.
        val highest = frequencies.last() * (1 + 0.5 * HANN_BANDWIDTH / quality)
        val spare = maxOf(0, ceil(log2(sampleRate / 2.0 / highest)).toInt() - 2)
        val early = minOf(spare, maxOf(0, Integer.numberOfTrailingZeros(hop) - octaves + 1))

        val topRate = sampleRate.toDouble() / (1 shl early)
        val topHop = hop shr early
        require(topHop % (1 shl (octaves - 1)) == 0) { "Hop $hop is too small for $octaves octaves" }
        var next: FloatSink? = null
        val finishers = ArrayDeque<() -> Unit>()
        for (octave in octaves - 1 downTo 0) { // 0 = the top octave
            val firstBin = bins - (octave + 1) * binsPerOctave
            val rate = topRate / (1 shl octave)
            val part = OctaveTransform(
                frequencies.copyOfRange(firstBin, firstBin + binsPerOctave), rate, topRate, quality, topHop shr octave, firstBin,
            )
            parts.add(part)
            val halver = next?.let { halver(it) }
            next = FloatSink { samples, count ->
                part.push(samples, count)
                halver?.push(samples, count)
            }
            finishers.addFirst {
                part.finish()
                halver?.finish()
            }
        }
        repeat(early) {
            val halver = halver(next!!)
            next = FloatSink { samples, count -> halver.push(samples, count) }
            finishers.addFirst { halver.finish() }
        }
        input = next!!
        finishAll = { finishers.forEach { it() } }
    }

    /** The frames that every octave has sent; before [finish] always fewer than [frameCount]. */
    val completeFrames: Int get() = parts.minOf { it.frames }

    /** How many frames are complete after [finish]. */
    val frameCount: Int get() = if (samplesIn == 0L) 0 else (samplesIn / hop).toInt() + 1

    fun push(samples: FloatArray, count: Int = samples.size) {
        samplesIn += count
        input.accept(samples, count)
    }

    fun finish() = finishAll()

    private fun halver(to: FloatSink) = SincResampler(2, 1, sqrt(2.0), to)

    /** The bins of one octave, on sound that is already at the octave's own rate. */
    private inner class OctaveTransform(
        frequencies: DoubleArray,
        rate: Double,
        topRate: Double,
        quality: Double,
        private val hop: Int,
        private val firstBin: Int,
    ) {
        private val fftSize = 1 shl ceil(log2(quality * rate / frequencies[0])).toInt()
        private val fft = RealFft(fftSize)
        private val filters = Array(frequencies.size) { i ->
            val length = quality * rate / frequencies[i]
            val scale = length / fftSize * sqrt(topRate / rate) / sqrt(quality * topRate / frequencies[i])
            Filter.of(wavelet(length, frequencies[i] / rate, scale), fft, fftSize)
        }
        private val values = FloatArray(frequencies.size)
        private val frame = DoubleArray(fftSize)

        // Starts with the silence before the song that the first frame, centred on sample 0, reads.
        private var buffer = FloatArray(fftSize + BUFFER_SAMPLES)
        private var buffered = fftSize / 2
        private var skip = 0
        var frames = 0
            private set

        fun push(samples: FloatArray, count: Int) {
            var from = 0
            while (from < count) {
                if (skip > 0) {
                    val skipped = minOf(skip, count - from)
                    skip -= skipped
                    from += skipped
                    continue
                }
                val taken = minOf(count - from, buffer.size - buffered)
                System.arraycopy(samples, from, buffer, buffered, taken)
                buffered += taken
                from += taken
                run()
            }
        }

        fun finish() = push(FloatArray(fftSize / 2), fftSize / 2)

        private fun run() {
            var start = 0
            while (start + fftSize <= buffered) {
                for (i in 0 until fftSize) frame[i] = buffer[start + i].toDouble()
                fft.spectrum(frame) { re, im -> for (i in filters.indices) values[i] = filters[i].magnitude(re, im) }
                sink.accept(frames++, firstBin, values, values.size)
                start += hop
            }
            // A hop can be longer than the frame: what lies between two frames is never read.
            val used = minOf(start, buffered)
            skip = start - used
            System.arraycopy(buffer, used, buffer, 0, buffered - used)
            buffered -= used
        }

        private fun wavelet(length: Double, cyclesPerSample: Double, scale: Double): Pair<DoubleArray, DoubleArray> {
            val from = floor(-length / 2).toInt()
            val size = floor(length / 2).toInt() - from
            val offset = (fftSize - size) / 2
            val window = DoubleArray(size) { 0.5 - 0.5 * cos(2 * PI * it / size) }
            val norm = scale / window.sum()
            val re = DoubleArray(fftSize)
            val im = DoubleArray(fftSize)
            for (i in 0 until size) {
                val angle = 2 * PI * cyclesPerSample * (from + i)
                re[offset + i] = cos(angle) * window[i] * norm
                im[offset + i] = sin(angle) * window[i] * norm
            }
            return re to im
        }
    }

    /** One bin's filter in the frequency domain, without the small values that add up to 1% (librosa's sparsity). */
    private class Filter(private val first: Int, private val re: DoubleArray, private val im: DoubleArray) {
        fun magnitude(spectrumRe: DoubleArray, spectrumIm: DoubleArray): Float {
            var a = 0.0
            var b = 0.0
            for (i in re.indices) {
                val x = spectrumRe[first + i]
                val y = spectrumIm[first + i]
                a += re[i] * x - im[i] * y
                b += re[i] * y + im[i] * x
            }
            return hypot(a, b).toFloat()
        }

        companion object {
            fun of(wavelet: Pair<DoubleArray, DoubleArray>, fft: RealFft, size: Int): Filter =
                fft.spectrum(wavelet.first, wavelet.second) { re, im ->
                    val magnitudes = DoubleArray(size / 2 + 1) { hypot(re[it], im[it]) }
                    val limit = SPARSITY * magnitudes.sum()
                    var sum = 0.0
                    val threshold = magnitudes.sorted().first { sum += it; sum >= limit }
                    val first = magnitudes.indexOfFirst { it >= threshold }
                    val last = magnitudes.indexOfLast { it >= threshold }
                    fun kept(part: DoubleArray) =
                        DoubleArray(last - first + 1) { if (magnitudes[first + it] >= threshold) part[first + it] else 0.0 }
                    Filter(first, kept(re), kept(im))
                }
        }
    }

    private companion object {
        const val C1_HZ = 32.70319566257483

        /** Width of the Hann window's main lobe in FFT bins (librosa's `window_bandwidth`). */
        const val HANN_BANDWIDTH = 1.50018310546875
        const val SPARSITY = 0.01
        const val BUFFER_SAMPLES = 8192
    }
}
