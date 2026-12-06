package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqFilter
import dev.musicplayer.music_player.bridge.EqFilterType
import dev.musicplayer.music_player.bridge.EqPoint
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class EqCurveTest {
    private val flat = DefaultOutputSounds.flat

    @Test
    fun `the grid is the design's 181 log-spaced points from 20 Hz to 20 kHz`() {
        assertEquals(181, EqCurve.gridFrequenciesHz.size)
        assertEquals(20.0, EqCurve.gridFrequenciesHz.first(), 1e-9)
        assertEquals(20_000.0, EqCurve.gridFrequenciesHz.last(), 1e-6)
        assertEquals(632.4555, EqCurve.gridFrequenciesHz[90], 1e-4) // 20 · 1000^(1/2)
    }

    @Test
    fun `filters run AutoEq first, then bass, treble, then the points, skipping 0 dB ones`() {
        val autoEq = EqFilter(EqFilterType.PEAK, 3000.0, -2.0, 2.0)
        val sound = flat.copy(
            bassDb = 3.0,
            trebleDb = 0.0005,
            points = listOf(EqPoint(500.0, 1.0, 1.0), EqPoint(900.0, 0.0, 1.0)),
            autoEqFilters = listOf(autoEq, EqFilter(EqFilterType.LOW_SHELF, 100.0, 0.001, 0.7)),
        )
        assertEquals(
            listOf(
                autoEq,
                EqFilter(EqFilterType.LOW_SHELF, 105.0, 3.0, 0.7),
                EqFilter(EqFilterType.PEAK, 500.0, 1.0, 1.0),
            ),
            EqCurve.filtersOf(sound),
        )
    }

    @Test
    fun `auto preamp rule follows the design`() {
        assertEquals(0.0, EqCurve.autoPreampDb(0.05), 0.0)
        assertEquals(-0.5, EqCurve.autoPreampDb(0.06), 0.0)
        assertEquals(-0.5, EqCurve.autoPreampDb(0.55), 0.0) // 0.1 step of slack rounds down
        assertEquals(-1.0, EqCurve.autoPreampDb(0.56), 0.0)
        assertEquals(-6.0, EqCurve.autoPreampDb(5.99), 0.0)
    }

    @Test
    fun `a +6 dB bass shelf alone needs a -6 dB preamp`() {
        assertEquals(-6.0, EqCurve.preampDbOf(flat.copy(bassDb = 6.0)), 0.0)
    }

    @Test
    fun `the phone's Vocal default needs a -4 dB preamp (peak 3_60 dB, checked in Python)`() {
        val phone = DefaultOutputSounds.forOutput(OutputRules.PHONE_ID)
        assertEquals(3.602958, EqCurve.responseDb(EqCurve.filtersOf(phone)).max(), 1e-5)
        assertEquals(-4.0, EqCurve.preampDbOf(phone), 0.0)
    }

    @Test
    fun `flat needs no preamp and a manual preamp is used as it is`() {
        assertEquals(0.0, EqCurve.preampDbOf(flat), 0.0)
        assertEquals(-2.5, EqCurve.preampDbOf(flat.copy(bassDb = 6.0, isPreampAuto = false, preampDb = -2.5)), 0.0)
    }

    @Test
    fun `with the equalizer off there are no filters and no preamp, but levelling stays`() {
        val spec = SoundChainSpec.of(flat.copy(isEqOn = false, bassDb = 6.0, isLevellingOn = true, targetLufs = -11.0))
        assertTrue(spec.filters.isEmpty())
        assertEquals(0.0, spec.preampDb, 0.0)
        assertTrue(spec.isLevellingOn)
        assertEquals(-11.0, spec.targetLufs, 0.0)
        assertFalse(SoundChainSpec.of(flat.copy(bassDb = 6.0)).filters.isEmpty())
    }
}
