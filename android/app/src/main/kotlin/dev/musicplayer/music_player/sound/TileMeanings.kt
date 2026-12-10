package dev.musicplayer.music_player.sound

import kotlin.math.pow
import kotlin.math.sqrt

/**
 * What the sheet's tiles and knobs mean for the engine where the two differ (design §1j part 9).
 * The Filter tile's amount is its cutoff, so the engine gets the filter alone and the cutoff and Q
 * worked out here. Knobs the screens do not show stay at the engine's standard, also when an
 * older settings file has them.
 */
object TileMeanings {
    /** The screens show no knob for these: 8D's depth is the tile's amount, Filter's cutoff too. */
    val HIDDEN_KEYS = setOf(
        EngineSetting.COMPRESSOR_DETECTOR.key,
        EngineSetting.EIGHT_D_BEATS.key,
        EngineSetting.EIGHT_D_DEPTH.key,
        EngineSetting.FILTER_CUTOFF.key,
        EngineSetting.PHASER_SPREAD.key,
    )

    private const val LOW_PASS = 0
    private const val HIGH_PASS = 1
    private const val BAND_PASS = 2

    private const val HIGHEST_HZ = 20_000.0
    private const val LOWEST_HZ = 20.0

    /** Low-pass: 20 kHz × 0.01^x (50 % = 2 kHz, 100 % = 200 Hz). */
    private const val LOW_PASS_FALL = 0.01

    /** High-pass: 20 Hz × 100^x (50 % = 200 Hz, 100 % = 2 kHz). */
    private const val HIGH_PASS_RISE = 100.0

    /** Band-pass: 20 Hz × 35^x to 20 kHz × 0.07^x (50 % = 120 Hz–5.3 kHz, 100 % = 700 Hz–1.4 kHz). */
    private const val BAND_LOW_RISE = 35.0
    private const val BAND_HIGH_FALL = 0.07

    /** Resonance 0 % is a flat filter (Butterworth); 100 % the engine's most, Q 10. Log between. */
    private const val FLAT_Q = 0.70710678
    private const val MOST_Q = 10.0

    /** tuning.json's standard Resonance: at it, the band-pass's −3 dB points are the edges the tile shows. */
    private const val STANDARD_RESONANCE = 20.0

    private const val FULL_PERCENT = 100.0

    /** The engine's settings for [settings] (the screens' values) with the Filter tile at [filterPercent]. */
    fun engineSettings(settings: Map<String, Double>, filterPercent: Long): Map<String, Double> {
        val shown = settings.filterKeys { it !in HIDDEN_KEYS }
        val x = filterPercent.coerceIn(0, FULL_PERCENT.toLong()) / FULL_PERCENT
        val type = shown[EngineSetting.FILTER_TYPE.key]?.toInt() ?: LOW_PASS
        val resonance = shown[EngineSetting.FILTER_RESONANCE.key] ?: STANDARD_RESONANCE
        val (cutoffHz, q) = filterOf(type, x, resonance)
        return shown + mapOf(EngineSetting.FILTER_CUTOFF.key to cutoffHz, EngineSetting.FILTER_RESONANCE.key to q)
    }

    /** The cutoff (band-pass: its centre) in Hz and the Q, for a tile share [x] from 0 to 1. */
    fun filterOf(type: Int, x: Double, resonancePercent: Double): Pair<Double, Double> {
        val q = qOf(resonancePercent)
        return when (type) {
            HIGH_PASS -> LOWEST_HZ * HIGH_PASS_RISE.pow(x) to q
            BAND_PASS -> {
                val (low, high) = bandEdges(x)
                val centre = sqrt(low * high)
                // A two-pole band-pass is 3 dB down where high − low = centre / Q.
                centre to centre / (high - low) * q / qOf(STANDARD_RESONANCE)
            }
            else -> HIGHEST_HZ * LOW_PASS_FALL.pow(x) to q
        }
    }

    fun bandEdges(x: Double): Pair<Double, Double> =
        LOWEST_HZ * BAND_LOW_RISE.pow(x) to HIGHEST_HZ * BAND_HIGH_FALL.pow(x)

    private fun qOf(resonancePercent: Double): Double =
        FLAT_Q * (MOST_Q / FLAT_Q).pow(resonancePercent.coerceIn(0.0, FULL_PERCENT) / FULL_PERCENT)
}
