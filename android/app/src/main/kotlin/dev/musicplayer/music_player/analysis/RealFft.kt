package dev.musicplayer.music_player.analysis

import kotlin.math.cos
import kotlin.math.sin

/**
 * Power spectrum |FFT(x)|² of a real frame whose size is a power of two, by an iterative radix-2
 * FFT. Not thread-safe: it reuses its work arrays, so give each thread its own.
 */
class RealFft(private val size: Int) {
    private val levels = Integer.numberOfTrailingZeros(size)
    private val re = DoubleArray(size)
    private val im = DoubleArray(size)
    private val cosTable = DoubleArray(size / 2) { cos(2.0 * Math.PI * it / size) }
    private val sinTable = DoubleArray(size / 2) { sin(2.0 * Math.PI * it / size) }
    private val bitReversed = IntArray(size) { Integer.reverse(it) ushr (Int.SIZE_BITS - levels) }

    init {
        require(size >= 2 && size and (size - 1) == 0) { "FFT size must be a power of two, got $size" }
    }

    /** Writes |X[k]|² for k = 0..size/2 into [power] (size/2 + 1 values). */
    fun powerSpectrum(frame: DoubleArray, power: DoubleArray) {
        transform(frame, null)
        for (k in 0..size / 2) power[k] = re[k] * re[k] + im[k] * im[k]
    }

    /** Calls [use] with the arrays of X's real and imaginary parts ([size] values each, reused by the next call). */
    fun <T> spectrum(frame: DoubleArray, imaginary: DoubleArray? = null, use: (DoubleArray, DoubleArray) -> T): T {
        transform(frame, imaginary)
        return use(re, im)
    }

    private fun transform(frame: DoubleArray, imaginary: DoubleArray?) {
        for (i in 0 until size) {
            re[bitReversed[i]] = frame[i]
            im[bitReversed[i]] = imaginary?.get(i) ?: 0.0
        }
        var half = 1
        while (half < size) {
            val tableStep = size / (half * 2)
            var start = 0
            while (start < size) {
                for (j in 0 until half) {
                    val c = cosTable[j * tableStep]
                    val s = sinTable[j * tableStep]
                    val a = start + j
                    val b = a + half
                    val tr = re[b] * c + im[b] * s
                    val ti = im[b] * c - re[b] * s
                    re[b] = re[a] - tr
                    im[b] = im[a] - ti
                    re[a] += tr
                    im[a] += ti
                }
                start += half * 2
            }
            half *= 2
        }
    }
}
