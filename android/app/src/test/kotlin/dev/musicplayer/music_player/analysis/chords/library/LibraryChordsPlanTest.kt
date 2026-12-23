package dev.musicplayer.music_player.analysis.chords.library

import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.SongChord
import dev.musicplayer.music_player.analysis.chords.SongChords
import dev.musicplayer.music_player.analysis.job.AnalysisSchedule
import dev.musicplayer.music_player.analysis.job.ProcessEnd
import dev.musicplayer.music_player.analysis.job.StringsXml.textOf
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class LibraryChordsPlanTest {
    private fun songs(vararg ids: Long) = ids.map { LibraryChordsSong(it, 180_000) }
    private fun run(vararg ids: Long) = LibraryChordsPlan.start(LibraryChordsState(), songs(*ids), ChordModel.FAST, onlyWhileCharging = false)
    private fun LibraryChordsState.ids() = pending.map { it.mediaStoreId }

    @Test
    fun `the run follows the library, deleted songs leave and new ones come last`() {
        val one = LibraryChordsPlan.finished(run(1, 2, 3), 1, hasFailed = false)
        val followed = LibraryChordsPlan.follow(one, songs(4, 1, 3), waitingResults = setOf(1))
        assertEquals(listOf(3L, 4L), followed.ids())
        assertEquals(3, followed.totalCount)
    }

    @Test
    fun `a new song starts no run by itself`() {
        assertEquals(LibraryChordsState(), LibraryChordsPlan.follow(LibraryChordsState(), songs(1), emptySet()))
        val done = LibraryChordsPlan.finished(run(1), 1, hasFailed = false)
        assertEquals(done, LibraryChordsPlan.follow(done, songs(2), emptySet()))
    }

    @Test
    fun `a failed song comes back only with another run`() {
        val failed = LibraryChordsPlan.finished(run(1, 2), 1, hasFailed = true)
        assertEquals(listOf(2L), LibraryChordsPlan.follow(failed, songs(1, 2), emptySet()).ids())
        assertEquals(listOf(1L, 2L), LibraryChordsPlan.start(failed, songs(1, 2), ChordModel.FAST, false).ids())
    }

    @Test
    fun `a song that crashed the app twice is given up, in every run of this build`() {
        val once = LibraryChordsPlan.diedOn(run(1, 2), 1, ProcessEnd.CRASH)
        assertEquals(listOf(1L, 2L), once.ids())
        val twice = LibraryChordsPlan.diedOn(once, 1, ProcessEnd.CRASH)
        assertEquals(listOf(2L), twice.ids())
        assertEquals(1, twice.doneCount)
        assertEquals(listOf(2L), LibraryChordsPlan.start(twice, songs(1, 2), ChordModel.FAST, false).ids())
        val updated = LibraryChordsPlan.forgetDeathsOfOtherBuilds(twice, build = 7)
        assertEquals(listOf(1L, 2L), LibraryChordsPlan.start(updated, songs(1, 2), ChordModel.FAST, false).ids())
    }

    @Test
    fun `five other ends of the app on one song give it up`() {
        var state = run(1)
        repeat(4) { state = LibraryChordsPlan.diedOn(state, 1, ProcessEnd.OTHER) }
        assertEquals(listOf(1L), state.ids())
        assertEquals(setOf(1L), LibraryChordsPlan.diedOn(state, 1, ProcessEnd.OTHER).givenUp)
    }

    @Test
    fun `AI features off, nothing is scheduled and the run stays`() {
        val off = run(1).copy(isAllowed = false)
        assertEquals(AnalysisSchedule.None, LibraryChordsPlan.schedule(off))
        assertEquals(AnalysisSchedule.Run(requiresCharging = false), LibraryChordsPlan.schedule(off.copy(isAllowed = true)))
    }

    @Test
    fun `the notification counts the run and says who goes first`() {
        val state = run(1, 2, 3, 4).copy(doneCount = 1).let { it.copy(pending = it.pending.drop(1)) }
        val look = LibraryChordsNotification.lookOf(state, isAfterSongAnalysis = false)!!
        assertEquals("25% · 1 of 4 songs", textOf(look.title))
        assertEquals("Analysing chords with Fast.", textOf(look.text))
        assertEquals("Analysing chords with Detailed.", textOf(LibraryChordsNotification.lookOf(state.copy(model = ChordModel.DETAILED), false)!!.text))
        assertEquals("Analysing chords goes on after the song analysis.", textOf(LibraryChordsNotification.lookOf(state, true)!!.text))
        assertNull(LibraryChordsNotification.lookOf(LibraryChordsState(), false))
    }

    @Test
    fun `a result reads back as it was, and a cut off one not at all`() {
        val result = LibraryChordsResult(
            ChordModel.DETAILED,
            200_000,
            SongChords(listOf(SongChord(0, 900, null, ""), SongChord(900, 2_000, 11, "m7-5", 4)), listOf(10, 520), 3, true),
        )
        val bytes = LibraryChordsCodec.encode(result)
        assertEquals(result, LibraryChordsCodec.decode(bytes))
        assertNull(LibraryChordsCodec.decode(bytes.copyOf(bytes.size - 1)))
        assertNull(LibraryChordsCodec.decode(byteArrayOf(9)))
    }
}
