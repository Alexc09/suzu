package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NO_BASS
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NO_CHORD_DETAIL
import java.util.concurrent.CancellationException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class TsumugiDecoderTest {
    private val decoder = TsumugiDecoder(neutralTables())

    /** Two beats a second, the first one at 0. */
    private val beats = DoubleArray(40) { it * 0.5 }
    private val downbeats = DoubleArray(10) { it * 2.0 }

    private fun heard(vararg chords: DetailSegment) = ChordProbabilities(chords.last().end).apply {
        for (chord in chords) for (f in chord.start until chord.end) hear(f, chord.detail, chord.bass, f == chord.start && f > 0)
    }

    private fun decode(vararg chords: DetailSegment) = decoder.decode(heard(*chords), beats, downbeats, 0)

    @Test
    fun the62QualitiesAreIn20Families() {
        assertEquals(62, TsumugiVocabulary.QUALITIES.distinct().size)
        assertEquals(20, TsumugiVocabulary.MEMBERS.size)
        assertEquals(745, TsumugiVocabulary.DETAILS)
        assertEquals(TsumugiVocabulary.FAMILY_OF[TsumugiVocabulary.QUALITIES.indexOf("m7")], TsumugiVocabulary.FAMILY_OF[TsumugiVocabulary.QUALITIES.indexOf("m7(9,11)")])
    }

    @Test
    fun findsChordsTensionsSlashBassAndSilence() {
        val chords = arrayOf(
            DetailSegment(0, 50, detailOf(0, ""), 0),
            DetailSegment(50, 100, detailOf(9, "m7(9)"), 9),
            DetailSegment(100, 150, detailOf(5, ""), 9),
            DetailSegment(150, 200, NO_CHORD_DETAIL, NO_BASS),
            DetailSegment(200, 250, detailOf(7, ""), 7),
        )
        assertEquals(chords.toList(), decode(*chords))
    }

    @Test
    fun aChordLongerThanEightBeatsIsOneChord() {
        val chords = arrayOf(DetailSegment(0, 300, detailOf(0, ""), 0), DetailSegment(300, 350, detailOf(7, ""), 7))
        assertEquals(chords.toList(), decode(*chords))
    }

    @Test
    fun aFlickerOfAFrameIsNoChord() {
        val found = decode(
            DetailSegment(0, 60, detailOf(0, ""), 0),
            DetailSegment(60, 61, detailOf(6, "m"), 6),
            DetailSegment(61, 120, detailOf(0, ""), 0),
        )
        assertEquals(listOf(DetailSegment(0, 120, detailOf(0, ""), 0)), found)
    }

    @Test
    fun aShortOpeningOnAnotherBassBelongsToThePlainChord() {
        val found = decode(DetailSegment(0, 12, detailOf(0, ""), 4), DetailSegment(12, 100, detailOf(0, ""), 0))
        assertEquals(listOf(DetailSegment(0, 100, detailOf(0, ""), 0)), found)
    }

    @Test
    fun oneSoundReadInTwoWaysIsOneChord() {
        // C6 and Am7 have the same notes.
        val found = decode(DetailSegment(0, 75, detailOf(0, "6"), 0), DetailSegment(75, 100, detailOf(9, "m7"), 0))
        assertEquals(listOf(DetailSegment(0, 100, detailOf(0, "6"), 0)), found)
    }

    @Test
    fun aBarHeardBadlyLearnsFromTheBarsThatRepeatIt() {
        val bars = List(10) { DetailSegment(it * 50, (it + 1) * 50, detailOf(if (it % 2 == 0) 0 else 7, ""), if (it % 2 == 0) 0 else 7) }
        val heard = heard(*bars.toTypedArray())
        // In bar 4 the network thinks C minor a little more likely than C.
        for (f in 200 until 250) {
            heard.detail[f * TsumugiVocabulary.DETAILS + detailOf(0, "")] = 0.43f
            heard.detail[f * TsumugiVocabulary.DETAILS + detailOf(0, "m")] = 0.47f
        }
        assertEquals(bars, decoder.decode(heard, beats, downbeats, 0))
        assertEquals(detailOf(0, "m"), decoder.decode(heard, beats, DoubleArray(0), 0)[4].detail)
    }

    @Test
    fun worksWithoutBeats() {
        val chords = arrayOf(DetailSegment(0, 57, detailOf(0, ""), 0), DetailSegment(57, 120, detailOf(7, ""), 7))
        assertEquals(chords.toList(), decoder.decode(heard(*chords), DoubleArray(0), DoubleArray(0), 0))
    }

    @Test
    fun canBeStopped() {
        val heard = heard(DetailSegment(0, 500, detailOf(0, ""), 0))
        assertThrows(CancellationException::class.java) { decoder.decode(heard, beats, downbeats, 0) { throw CancellationException() } }
    }
}
