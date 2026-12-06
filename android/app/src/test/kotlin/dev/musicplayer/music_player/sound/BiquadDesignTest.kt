package dev.musicplayer.music_player.sound

import org.junit.Assert.assertEquals
import org.junit.Test

/**
 * Reference numbers worked out apart from this code, in Python from the Audio EQ Cookbook
 * formulas (normalised by a0), and hard-coded here.
 */
class BiquadDesignTest {
    private val tolerance = 1e-12

    @Test
    fun `peak 1 kHz +6 dB Q 1 at 48 kHz matches the cookbook`() {
        assertCoefficients(
            BiquadDesign.peak(1000.0, 6.0, 1.0, 48_000.0),
            1.043953086990335, -1.895320723936596, 0.867722284759857, -1.895320723936596, 0.911675371750192,
        )
    }

    @Test
    fun `low shelf 105 Hz +6 dB Q 0_7 at 48 kHz matches the cookbook`() {
        assertCoefficients(
            BiquadDesign.lowShelf(105.0, 6.0, 0.7, 48_000.0),
            1.003412741632977, -1.983416232785916, 0.980268147537686, -1.983482239777623, 0.983614882178956,
        )
    }

    @Test
    fun `high shelf 8 kHz -4 dB Q 0_7 at 44_1 kHz matches the cookbook`() {
        assertCoefficients(
            BiquadDesign.highShelf(8000.0, -4.0, 0.7, 44_100.0),
            0.749382129832306, -0.284534488071690, 0.144274976151695, -0.629092609460731, 0.238215227373042,
        )
    }

    @Test
    fun `magnitude of a peak is its gain at the centre and about 0 dB far away`() {
        val peak = BiquadDesign.peak(1000.0, 6.0, 1.0, 48_000.0)
        assertEquals(6.0, BiquadDesign.magnitudeDb(peak, 1000.0, 48_000.0), 1e-9)
        assertEquals(0.0652, BiquadDesign.magnitudeDb(peak, 100.0, 48_000.0), 1e-4)
        assertEquals(0.0476, BiquadDesign.magnitudeDb(peak, 10_000.0, 48_000.0), 1e-4)
    }

    @Test
    fun `a filter above the Nyquist frequency is pulled below it instead of breaking`() {
        val tooHigh = BiquadDesign.peak(20_000.0, 6.0, 1.0, 22_050.0)
        listOf(tooHigh.b0, tooHigh.b1, tooHigh.b2, tooHigh.a1, tooHigh.a2).forEach { check(it.isFinite()) }
        assertEquals(6.0, BiquadDesign.magnitudeDb(tooHigh, 22_050.0 * 0.49, 22_050.0), 1e-9)
    }

    private fun assertCoefficients(actual: BiquadCoefficients, b0: Double, b1: Double, b2: Double, a1: Double, a2: Double) {
        assertEquals(b0, actual.b0, tolerance)
        assertEquals(b1, actual.b1, tolerance)
        assertEquals(b2, actual.b2, tolerance)
        assertEquals(a1, actual.a1, tolerance)
        assertEquals(a2, actual.a2, tolerance)
    }
}
