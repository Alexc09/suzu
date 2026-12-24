package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.NoSound
import dev.musicplayer.music_player.analysis.wholePieceFinder
import java.util.Random
import kotlin.math.abs
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Songs whose beats are found in more than one piece. */
class SongBeatsTest {
    private val rate = 100

    /** Beats every half second; each piece hears them up to 30 ms early or late, in its own way. */
    private fun shakyFinder(seed: Long): BeatFinder {
        val random = Random(seed)
        return wholePieceFinder { samples, count, rate, _ ->
            val beats = (0 until count).filter { samples[it] == 1f }.map { it.toDouble() / rate + (random.nextDouble() - 0.5) * 0.06 }
            BeatsAndKey(beats.toDoubleArray(), "A minor")
        }
    }

    @Test
    fun noBeatIsLostOrDoubledBetweenTwoPieces() {
        for (seed in 0L until 50L) {
            // The overlaps' middles are on a beat: each piece may put it on another side.
            val beats = SongBeats(shakyFinder(seed), rate, null, pieceSeconds = 60) { true }
            beats.push(FloatArray(rate * 1000) { if (it % 50 == 0) 1f else 0f }, rate * 1000)
            val found = beats.finish().beats
            assertEquals("seed $seed", 2000, found.size)
            found.forEachIndexed { i, time -> assertEquals("beat $i", i / 2.0, time, 0.031) }
        }
    }

    @Test
    fun settledBeatsAreTheFirstOnesOfTheSong() {
        val settled = ArrayList<DoubleArray>()
        val beats = SongBeats(shakyFinder(1), rate, null, pieceSeconds = 60, onSettled = { settled.add(it) }) { true }
        beats.push(FloatArray(rate * 200) { if (it % 50 == 0) 1f else 0f }, rate * 200)
        val found = beats.finish().beats
        assertEquals(3, settled.size)
        for (part in settled) assertArrayEquals(found.copyOf(part.size), part, 0.0)
        assertTrue(abs(settled.last().last() - 150) < 1)
    }

    @Test
    fun aShortRestOfTheSongDoesNotDecideItsKey() {
        val keys = ArrayDeque(listOf("C major", "B major", "B major"))
        // 60 s, 50 s more, then 5 s more: B major has 55 s.
        val beats = SongBeats(wholePieceFinder { _, _, _, _ -> BeatsAndKey(DoubleArray(0), keys.removeFirst()) }, rate, null, pieceSeconds = 60) { true }
        beats.push(FloatArray(rate * 115), rate * 115)
        assertEquals("C major", beats.finish().key)
    }

    @Test
    fun aLongSongWithAHighRateGetsShorterPiecesInsteadOfALargerSound() {
        fun largestPiece(rate: Int, seconds: Long): Int {
            var largest = 0L
            val finder = BeatFinder { _, frames -> NoSound.also { largest = maxOf(largest, frames) } }
            SongBeats(finder, rate, seconds * rate, pieceSeconds = 60) { true }.finish()
            return largest.toInt()
        }
        assertEquals(48_000 * 60, largestPiece(192_000, 61))
        assertEquals("a song in one piece stays in one", 192_000 * 60, largestPiece(192_000, 60))
        assertEquals(44_100 * 60, largestPiece(44_100, 61))
    }
}
