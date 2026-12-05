package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqFilter
import dev.musicplayer.music_player.bridge.EqFilterType
import dev.musicplayer.music_player.bridge.OutputSound
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.pow

/**
 * One output's equalizer as a list of filters, and the auto preamp worked out from it. The rules
 * and the frequency grid are the design prototype's (tonal-sound.js `allFilters`, `response`,
 * `autoPre`), so the app's "may clip" warning and the sound agree.
 */
object EqCurve {
    /** The Bass slider: a low shelf at 105 Hz. */
    const val BASS_SHELF_HZ = 105.0

    /** The Treble slider: a high shelf at 8 kHz. */
    const val TREBLE_SHELF_HZ = 8000.0

    /** Both shelves are gentle: Q 0.7. */
    const val SHELF_Q = 0.7

    /** A filter this close to 0 dB changes nothing, so it is left out. */
    const val SKIPPED_GAIN_DB = 0.001

    /** The curve is measured at this rate, whatever the song's rate, as in the design. */
    const val GRID_SAMPLE_RATE_HZ = 48_000.0

    /** 181 points, log-spaced from 20 Hz to 20 kHz: 20 · 1000^(i/180). */
    const val GRID_POINT_COUNT = 181
    private const val GRID_LOWEST_HZ = 20.0
    private const val GRID_SPAN_RATIO = 1000.0

    /** A peak up to this many dB needs no preamp. */
    private const val NO_PREAMP_PEAK_DB = 0.05

    /** The preamp is rounded to half dB steps... */
    private const val PREAMP_STEPS_PER_DB = 2.0

    /** ...and a peak up to 0.1 step over a half dB rounds down, as in the design. */
    private const val PREAMP_ROUNDING_SLACK_STEPS = 0.1

    val gridFrequenciesHz: DoubleArray = DoubleArray(GRID_POINT_COUNT) { i ->
        GRID_LOWEST_HZ * GRID_SPAN_RATIO.pow(i / (GRID_POINT_COUNT - 1).toDouble())
    }

    /**
     * Every filter that changes the sound, in the order they run: the AutoEq headphone correction
     * first, then the Bass and Treble shelves, then the user's points.
     */
    fun filtersOf(sound: OutputSound): List<EqFilter> {
        val shelves = listOf(
            EqFilter(EqFilterType.LOW_SHELF, BASS_SHELF_HZ, sound.bassDb, SHELF_Q),
            EqFilter(EqFilterType.HIGH_SHELF, TREBLE_SHELF_HZ, sound.trebleDb, SHELF_Q),
        )
        val points = sound.points.map { EqFilter(EqFilterType.PEAK, it.frequencyHz, it.gainDb, it.q) }
        return (sound.autoEqFilters + shelves + points).filter { abs(it.gainDb) > SKIPPED_GAIN_DB }
    }

    /** The summed gain of [filters] in dB at each grid frequency. */
    fun responseDb(filters: List<EqFilter>): DoubleArray {
        val designed = filters.map {
            BiquadDesign.design(it.type, it.frequencyHz, it.gainDb, it.q, GRID_SAMPLE_RATE_HZ)
        }
        return DoubleArray(GRID_POINT_COUNT) { i ->
            designed.sumOf { BiquadDesign.magnitudeDb(it, gridFrequenciesHz[i], GRID_SAMPLE_RATE_HZ) }
        }
    }

    /** Minus the curve's peak, rounded up to a half dB, so the loudest frequency stays at 0 dB. */
    fun autoPreampDb(peakDb: Double): Double =
        if (peakDb <= NO_PREAMP_PEAK_DB) {
            0.0
        } else {
            -ceil(peakDb * PREAMP_STEPS_PER_DB - PREAMP_ROUNDING_SLACK_STEPS) / PREAMP_STEPS_PER_DB
        }

    /** The preamp this output plays with: auto from its curve, or the user's own value. */
    fun preampDbOf(sound: OutputSound, filters: List<EqFilter> = filtersOf(sound)): Double =
        if (sound.isPreampAuto) autoPreampDb(responseDb(filters).maxOrNull() ?: 0.0) else sound.preampDb
}
