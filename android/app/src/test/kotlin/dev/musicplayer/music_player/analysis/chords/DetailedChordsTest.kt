package dev.musicplayer.music_player.analysis.chords

import java.util.concurrent.CancellationException
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class DetailedChordsTest {
    private val rhythm = rhythmOf(200.0)
    private val decoder = TsumugiDecoder(neutralTables())
    private var calls = 0

    /** Hears a chord whose root is written in the sound: root / 100 on the left, bass / 100 on the right. */
    private val network = DetailedNetwork { sound, _, _, into ->
        calls++
        var before = -1
        for (f in 0 until DetailedChords.WINDOW_FRAMES) {
            val at = f * DetailedChords.SAMPLES_PER_FRAME + 5
            val root = Math.round(sound[at] * 100)
            into.hear(f, detailOf(root, ""), Math.round(sound[DetailedChords.WINDOW_SAMPLES + at] * 100), f > 0 && root != before)
            before = root
        }
    }

    private fun rhythmOf(seconds: Double): SongRhythm {
        val beats = DoubleArray((seconds * 2).toInt()) { it * 0.5 }
        return SongRhythm(beats, beats.filterIndexed { i, _ -> i % 4 == 0 }.toDoubleArray(), 0, false)
    }

    /** A new root every 2 s; every third chord has its fifth in the bass. */
    private fun root(frame: Int) = frame / 50 * 5 % 12
    private fun bass(frame: Int) = if (frame / 50 % 3 == 2) (root(frame) + 7) % 12 else root(frame)

    private fun expected(frames: Int) = (0 until frames step 50).map {
        SongChord(it * 40L, minOf(it + 50, frames) * 40L, root(it), "", bass(it).takeIf { bass -> bass != root(it) })
    }

    private fun push(chords: DetailedChords, frames: Int, onWindow: () -> Unit): List<SongChord> {
        chords.restart()
        val chunk = 3000
        val total = frames * DetailedChords.SAMPLES_PER_FRAME
        for (from in 0 until total step chunk) {
            val count = minOf(chunk, total - from)
            chords.pushLeft(FloatArray(count) { root((from + it) / DetailedChords.SAMPLES_PER_FRAME) / 100f }, count)
            chords.pushRight(FloatArray(count) { bass((from + it) / DetailedChords.SAMPLES_PER_FRAME) / 100f }, count)
            chords.run(network, onWindow)
        }
        return chords.finish(network, frames * 40L, onWindow)
    }

    private fun song(frames: Int, pieceFrames: Int = DetailedChords.PIECE_FRAMES) =
        DetailedChords(rhythm, decoder, frames.toLong() * DetailedChords.SAMPLES_PER_FRAME, pieceFrames)

    @Test
    fun theWindowsFitTogether() {
        assertEquals(expected(2000), push(song(2000), 2000) {})
        assertEquals(12, calls)
    }

    @Test
    fun aSongShorterThanAWindow() = assertEquals(expected(150), push(song(150), 150) {})

    @Test
    fun aSongWithoutSoundHasNoChords() = assertEquals(emptyList<SongChord>(), push(song(0), 0) {})

    @Test
    fun aLongSongInPiecesHasTheSameChords() = assertEquals(expected(5000), push(song(5000, pieceFrames = 1700), 5000) {})

    @Test
    fun progressGrowsEvenlyWithTheWindows() {
        val song = song(2000)
        val steps = LinkedHashSet<Double>()
        push(song, 2000) { steps.add(song.done) }
        assertArrayEquals(DoubleArray(12) { (it + 1) / 12.0 }, steps.filter { it > 0 }.toDoubleArray(), 1e-9)
    }

    @Test
    fun aStoppedSongGoesOnWhereItWas() {
        val song = song(5000, pieceFrames = 1700)
        var restarts = 0
        var found: List<SongChord>? = null
        var asked = 0
        val stops = setOf(3, 4, 12, 20, 27, 40, 60, 61, 90, 130)
        while (found == null) {
            found = try {
                // Also stops in the middle of the decoder, which asks too.
                push(song, 5000) { if (++asked in stops) throw CancellationException() }
            } catch (e: CancellationException) {
                restarts++
                null
            }
        }
        assertEquals(expected(5000), found)
        assertEquals(stops.size, restarts)
        // A window runs again only when the decoder of a piece was stopped in it.
        assertTrue("$calls windows", calls in 30..30 + restarts)
    }

    @Test
    fun stopsBetweenWindows() {
        assertThrows(CancellationException::class.java) { push(song(2000), 2000) { throw CancellationException() } }
        assertEquals(1, calls)
    }
}
