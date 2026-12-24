package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.wholePieceFinder
import org.junit.Assert.assertEquals
import org.junit.Test

class ChordTimingTest {
    @Test
    fun aShortChordsTimeGoesToTheNextChord() {
        val found = ChordTiming.dropShort(listOf(Segment(0.0, 2.0, 1), Segment(2.0, 2.3, 2), Segment(2.3, 4.0, 3)))
        assertEquals(listOf(Segment(0.0, 2.0, 1), Segment(2.0, 4.0, 3)), found)
    }

    @Test
    fun shortChordsInARowGiveOneChord() {
        val found = ChordTiming.dropShort(listOf(Segment(0.0, 2.0, 1), Segment(2.0, 2.3, 2), Segment(2.3, 2.6, 3), Segment(2.6, 4.0, 4)))
        assertEquals(listOf(Segment(0.0, 2.0, 1), Segment(2.0, 2.6, 3), Segment(2.6, 4.0, 4)), found)
    }

    @Test
    fun aVeryShortSongKeepsItsLastChord() {
        assertEquals(listOf(Segment(0.0, 0.4, 2)), ChordTiming.dropShort(listOf(Segment(0.0, 0.2, 1), Segment(0.2, 0.4, 2))))
    }

    @Test
    fun changesMoveToTheHalfBeatWhereTheNotesChange() {
        val chords = listOf(Segment(0.0, 2.1, 1), Segment(2.1, 4.0, 2))
        val beats = doubleArrayOf(1.0, 2.0, 2.5, 3.0)
        assertEquals(2.25, ChordTiming.snap(chords, beats) { if (it == 2.25) 1.0 else 0.1 }[1].start, 1e-9)
        assertEquals(2.0, ChordTiming.snap(chords, beats) { 0.5 }[1].start, 1e-9)
    }

    @Test
    fun withoutBeatsTheTimesStay() {
        val chords = listOf(Segment(0.0, 2.1, 1), Segment(2.1, 4.0, 2))
        assertEquals(chords, ChordTiming.snap(chords, doubleArrayOf()) { 1.0 })
    }

    /** A made-up network: C minor (class 0) for the first 10 s of frames, then G major (7 · 14 + 1), then "unknown". */
    @Test
    fun theNetworksClassesBecomeChordsOverTheWholeSong() {
        val chords = FastChords()
        chords.push(FloatArray(FastChords.SAMPLE_RATE * 30), FastChords.SAMPLE_RATE * 30)
        chords.finish()
        var window = 0
        val found = chords.find({
            val start = window++ * 54
            FloatArray(108 * 170).also { scores ->
                for (f in 0 until 108) scores[f * 170 + (if (start + f < 108) 0 else if (start + f < 216) 99 else 168)] = 1f
            }
        }, doubleArrayOf()) {}
        assertEquals(listOf(0, 7, null), found.map { it.root })
        assertEquals(listOf("m", "", ""), found.map { it.quality })
        assertEquals(0L, found.first().startMs)
        assertEquals(30_000L, found.last().endMs)
        assertEquals(found[1].startMs, found[0].endMs)
        assertEquals(108 * 2048 / 22.05 - 46, found[1].startMs.toDouble(), 2.0)
    }

    @Test
    fun beatsOfALongSongAreFoundInPiecesThatMeet() {
        val pieces = ArrayList<Int>()
        // Finds the beats where the made-up sound is 1: every half second.
        val finder = wholePieceFinder { samples, count, rate, _ ->
            pieces.add(count)
            BeatsAndKey((0 until count).filter { samples[it] == 1f }.map { it.toDouble() / rate }.toDoubleArray(), "A minor")
        }
        val beats = SongBeats(finder, 100, null, pieceSeconds = 60) { true }
        val sound = FloatArray(100 * 200) { if (it % 50 == 0) 1f else 0f }
        sound.asList().chunked(333).forEach { beats.push(it.toFloatArray(), it.size) }
        val found = beats.finish()
        assertEquals((0 until 400).map { it / 2.0 }, found.beats.toList())
        assertEquals("A minor", found.key)
        assertEquals(4, pieces.size)
    }
}
