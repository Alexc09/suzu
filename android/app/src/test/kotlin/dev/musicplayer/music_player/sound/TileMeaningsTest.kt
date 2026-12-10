package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

class TileMeaningsTest {
    private fun effects(filter: Long, settings: Map<String, Double> = emptyMap()) =
        SoundEffects(true, 0, ReverbRoom.STAGE, 0, 0, 0, 0, 0, 0, 0, 0, filter, 0, settings)

    private fun cutoffAndQ(filter: Long, settings: Map<String, Double> = emptyMap()): Pair<Float, Float> {
        val values = EffectTargets.of(effects(filter, settings)).settings.values
        return values[EngineSetting.FILTER_CUTOFF.ordinal] to values[EngineSetting.FILTER_RESONANCE.ordinal]
    }

    @Test
    fun `the Filter tile's amount is the cutoff the design shows, and the engine plays the filter alone`() {
        assertEquals(1f, EffectTargets.of(effects(50)).filter, 0f)
        assertEquals(0f, EffectTargets.of(effects(0)).filter, 0f)
        // Low-pass (the standard): 5 % about 16 kHz, 50 % 2 kHz, 100 % 200 Hz.
        assertEquals(15_887f, cutoffAndQ(5).first, 1f)
        assertEquals(2_000f, cutoffAndQ(50).first, 0.1f)
        assertEquals(200f, cutoffAndQ(100).first, 0.1f)
        // High-pass: 50 % 200 Hz, 100 % 2 kHz.
        val high = mapOf("filterType" to 1.0)
        assertEquals(200f, cutoffAndQ(50, high).first, 0.1f)
        assertEquals(2_000f, cutoffAndQ(100, high).first, 0.1f)
    }

    @Test
    fun `band-pass is 3 dB down at the two edges the tile shows, at the standard resonance`() {
        for ((percent, edges) in listOf(50L to (118.3 to 5_292.0), 70L to (241.5 to 3_108.0), 100L to (700.0 to 1_400.0))) {
            val (centre, q) = cutoffAndQ(percent, mapOf("filterType" to 2.0))
            // A two-pole band-pass: low × high = centre², high − low = centre / Q.
            val width = centre / q
            val low = -width / 2 + kotlin.math.sqrt(width * width / 4 + centre * centre)
            assertEquals("$percent %", edges.first, low.toDouble(), edges.first * 0.01)
            assertEquals("$percent %", edges.second, (low + width).toDouble(), edges.second * 0.01)
        }
    }

    @Test
    fun `resonance 0 is a flat filter and 100 the engine's most`() {
        assertEquals(0.7071f, cutoffAndQ(50, mapOf("filterResonance" to 0.0)).second, 0.001f)
        assertEquals(1.2f, cutoffAndQ(50).second, 0.01f)  // the standard, 20 %
        assertEquals(10f, cutoffAndQ(50, mapOf("filterResonance" to 100.0)).second, 0.001f)
    }

    @Test
    fun `knobs the screens do not show stay standard, also from an older file`() {
        val old = mapOf("eightDDepth" to 30.0, "eightDBeats" to 4.0, "compressorDetector" to 0.0, "phaserSpread" to 90.0, "filterCutoff" to 300.0)
        val values = EffectTargets.of(effects(0, old)).settings.values
        for (key in listOf("eightDDepth", "eightDBeats", "compressorDetector", "phaserSpread")) {
            assert(values[EngineSetting.of(key)!!.ordinal].isNaN()) { key }
        }
        assertFalse(cutoffAndQ(50, old).first == 300f)
    }
}
