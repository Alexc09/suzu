package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqFilterType
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.log10
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * One second-order filter, already divided by a0, so
 * y[n] = b0·x[n] + b1·x[n−1] + b2·x[n−2] − a1·y[n−1] − a2·y[n−2].
 */
data class BiquadCoefficients(
    val b0: Double,
    val b1: Double,
    val b2: Double,
    val a1: Double,
    val a2: Double,
)

/**
 * Filter design from Robert Bristow-Johnson's "Audio EQ Cookbook", the same formulas as the
 * design prototype (tonal-sound.js `coefs`), so the curve the app draws is the curve you hear.
 */
object BiquadDesign {
    /** Shelf and peak gain use A = 10^(gain/40) (the cookbook's amplitude for peaks and shelves). */
    private const val GAIN_DB_PER_AMPLITUDE_DECADE = 40.0

    /** Power ratio to dB: 10·log10. */
    private const val DB_PER_POWER_DECADE = 10.0

    /**
     * Filters at or above this fraction of the sample rate are pulled down to it: the cookbook's
     * formulas break above the Nyquist frequency (half the rate), which a 12 kHz point on a
     * 22.05 kHz file would otherwise reach.
     */
    private const val MAX_FREQUENCY_FRACTION_OF_RATE = 0.49

    fun design(type: EqFilterType, frequencyHz: Double, gainDb: Double, q: Double, sampleRateHz: Double) =
        when (type) {
            EqFilterType.PEAK -> peak(frequencyHz, gainDb, q, sampleRateHz)
            EqFilterType.LOW_SHELF -> lowShelf(frequencyHz, gainDb, q, sampleRateHz)
            EqFilterType.HIGH_SHELF -> highShelf(frequencyHz, gainDb, q, sampleRateHz)
        }

    fun peak(frequencyHz: Double, gainDb: Double, q: Double, sampleRateHz: Double): BiquadCoefficients {
        val p = Parameters(frequencyHz, gainDb, q, sampleRateHz)
        return normalised(
            b0 = 1 + p.alpha * p.amplitude,
            b1 = -2 * p.cosW0,
            b2 = 1 - p.alpha * p.amplitude,
            a0 = 1 + p.alpha / p.amplitude,
            a1 = -2 * p.cosW0,
            a2 = 1 - p.alpha / p.amplitude,
        )
    }

    fun lowShelf(frequencyHz: Double, gainDb: Double, q: Double, sampleRateHz: Double): BiquadCoefficients {
        val p = Parameters(frequencyHz, gainDb, q, sampleRateHz)
        val a = p.amplitude
        return normalised(
            b0 = a * ((a + 1) - (a - 1) * p.cosW0 + p.shelfTerm),
            b1 = 2 * a * ((a - 1) - (a + 1) * p.cosW0),
            b2 = a * ((a + 1) - (a - 1) * p.cosW0 - p.shelfTerm),
            a0 = (a + 1) + (a - 1) * p.cosW0 + p.shelfTerm,
            a1 = -2 * ((a - 1) + (a + 1) * p.cosW0),
            a2 = (a + 1) + (a - 1) * p.cosW0 - p.shelfTerm,
        )
    }

    fun highShelf(frequencyHz: Double, gainDb: Double, q: Double, sampleRateHz: Double): BiquadCoefficients {
        val p = Parameters(frequencyHz, gainDb, q, sampleRateHz)
        val a = p.amplitude
        return normalised(
            b0 = a * ((a + 1) + (a - 1) * p.cosW0 + p.shelfTerm),
            b1 = -2 * a * ((a - 1) + (a + 1) * p.cosW0),
            b2 = a * ((a + 1) + (a - 1) * p.cosW0 - p.shelfTerm),
            a0 = (a + 1) - (a - 1) * p.cosW0 + p.shelfTerm,
            a1 = 2 * ((a - 1) - (a + 1) * p.cosW0),
            a2 = (a + 1) - (a - 1) * p.cosW0 - p.shelfTerm,
        )
    }

    /** The filter's gain in dB at [frequencyHz] (|H(e^jw)| on the unit circle). */
    fun magnitudeDb(c: BiquadCoefficients, frequencyHz: Double, sampleRateHz: Double): Double {
        val w = 2 * PI * frequencyHz / sampleRateHz
        val cos1 = cos(w)
        val sin1 = sin(w)
        val cos2 = cos(2 * w)
        val sin2 = sin(2 * w)
        val numeratorReal = c.b0 + c.b1 * cos1 + c.b2 * cos2
        val numeratorImaginary = c.b1 * sin1 + c.b2 * sin2
        val denominatorReal = 1 + c.a1 * cos1 + c.a2 * cos2
        val denominatorImaginary = c.a1 * sin1 + c.a2 * sin2
        val numeratorPower = numeratorReal * numeratorReal + numeratorImaginary * numeratorImaginary
        val denominatorPower = denominatorReal * denominatorReal + denominatorImaginary * denominatorImaginary
        return DB_PER_POWER_DECADE * log10(numeratorPower / denominatorPower)
    }

    private fun normalised(b0: Double, b1: Double, b2: Double, a0: Double, a1: Double, a2: Double) =
        BiquadCoefficients(b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0)

    /** The cookbook's intermediate values. */
    private class Parameters(frequencyHz: Double, gainDb: Double, q: Double, sampleRateHz: Double) {
        val amplitude = 10.0.pow(gainDb / GAIN_DB_PER_AMPLITUDE_DECADE)
        private val w0 = 2 * PI * minOf(frequencyHz, sampleRateHz * MAX_FREQUENCY_FRACTION_OF_RATE) / sampleRateHz
        val cosW0 = cos(w0)
        val alpha = sin(w0) / (2 * q)
        val shelfTerm = 2 * sqrt(amplitude) * alpha
    }
}
