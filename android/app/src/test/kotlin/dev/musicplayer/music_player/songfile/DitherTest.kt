package dev.musicplayer.music_player.songfile

import kotlin.math.abs
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class DitherTest {
    private val sound = SongFileSounds.stereoSong(0.5)

    @Test
    fun `the same sound gives the same samples, however it is cut`() {
        val whole = roundedOf(sound, SampleBits.SIXTEEN)
        val inPieces = IntArray(sound.size)
        val dither = Dither(SampleBits.SIXTEEN)
        for (from in sound.indices step 777) {
            val piece = IntArray(minOf(777, sound.size - from))
            dither.round(sound, from, piece.size, piece)
            piece.copyInto(inPieces, from)
        }
        assertArrayEquals(whole, inPieces)
    }

    @Test
    fun `silence stays silence, also after sound`() {
        for (bits in SampleBits.entries) {
            val rounded = roundedOf(sound.copyOf(1_000) + FloatArray(1_000) + floatArrayOf(-0f), bits)
            assertTrue(rounded.drop(1_000).all { it == 0 })
        }
    }

    @Test
    fun `samples off the scale are cut and never turn over`() {
        val wild = floatArrayOf(1f, 1.5f, 1e30f, Float.POSITIVE_INFINITY, -1.5f, -1e30f, Float.NEGATIVE_INFINITY, Float.NaN)
        // Full scale itself may lose the dither's step.
        assertEquals(32_767.0, roundedOf(wild, SampleBits.SIXTEEN)[0].toDouble(), 1.0)
        assertArrayEquals(intArrayOf(32_767, 32_767, 32_767, -32_768, -32_768, -32_768, 0), roundedOf(wild, SampleBits.SIXTEEN).copyOfRange(1, 8))
        assertArrayEquals(
            intArrayOf(8_388_607, 8_388_607, 8_388_607, -8_388_608, -8_388_608, -8_388_608, 0),
            roundedOf(wild, SampleBits.TWENTY_FOUR).copyOfRange(1, 8),
        )
    }

    @Test
    fun `a level between two steps is kept on average, and the noise is as strong everywhere`() {
        for (step in listOf(0.1, 0.5, 0.75)) {
            val level = 100 + step
            val rounded = roundedOf(FloatArray(200_000) { (level / 32_768).toFloat() }, SampleBits.SIXTEEN)
            assertEquals(level, rounded.average(), 0.01)
            // TPDF: a quarter of a step squared, wherever the level lies. Without dither it is 0 to 0.25.
            assertEquals(0.25, rounded.sumOf { (it - level) * (it - level) } / rounded.size, 0.005)
            assertTrue(rounded.all { abs(it - level) <= 1.5 })
        }
    }

    @Test
    fun `the noise of neighbours has nothing in common`() {
        val level = 100.0
        val errors = roundedOf(FloatArray(200_000) { (level / 32_768).toFloat() }, SampleBits.SIXTEEN).map { it - level }
        for (distance in 1..4) assertEquals(0.0, errors.zip(errors.drop(distance)) { a, b -> a * b }.average(), 0.005)
    }

    @Test
    fun `only a song of more than 16 bits needs 24`() {
        assertEquals(listOf(16, 16, 24, 24, 24), listOf(8, 16, 20, 24, 32).map { SampleBits.forSong(it).count })
    }
}
