package dev.musicplayer.music_player.fullbackup

import android.content.Context
import android.content.ContextWrapper
import android.content.SharedPreferences
import dev.musicplayer.music_player.fullbackup.SongRestoreJobsKit.Companion.PHONE
import dev.musicplayer.music_player.songfile.SongFileRoom
import java.io.IOException
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongRestoreJobsTest {
    private val kit = SongRestoreJobsKit()
    private val first = kit.Process("first")
    private val songsBack = SongRestoreState.Ended(SongRestoreEnding.SongsBack, addedSongs = 2)
    private val both = setOf("$PHONE/Music/Pop/one.mp3", "$PHONE/Music/Songs/two.mp3")

    /** Nothing of the closed app runs any more. */
    private class AppClosed : Error()

    @Before
    fun setUp() = kit.reset()

    private fun assertPlaylistsWait(process: SongRestoreJobsKit.Process, where: String = "") {
        val waiting = process.waiting.read()
        assertNotNull(where, waiting)
        assertEquals(where, listOf(2, 1, 1, 1), waiting!!.run { listOf(added, hereAlready, leftOut, pieceCount) })
        assertArrayEquals(where, SongRestoreJobsKit.SMALL_ZIP, waiting.smallZip.readBytes())
        val expected = listOf(
            SongOutcome.Here("$PHONE/Music/Pop/one.mp3", isNew = true),
            SongOutcome.Here("$PHONE/Music/Songs/two.mp3", isNew = true),
            SongOutcome.Here("$PHONE/Music/here.mp3", isNew = false),
            SongOutcome.Missing(SongProblem.IN_THE_WAY, "$PHONE/Music/blocked.mp3"),
        )
        assertEquals(where, kit.songs.map { it.first }.zip(expected, ::PlacedSong), process.waiting.songs(waiting.id, 0))
        assertEquals(where, both, kit.newSongs())
    }

    @Test
    fun `the songs are back and the playlists wait, through every restart, until Flutter forgets them`() {
        first.startAndRun()
        assertEquals(songsBack, first.end)
        assertPlaylistsWait(first)
        first.jobs.forgetEnd()
        for (run in listOf("second", "third")) {
            val next = kit.nextStart(run)
            assertNull(next.end)
            assertPlaylistsWait(next, run)
        }
        val last = kit.nextStart("last")
        last.waiting.forget("another restore")
        assertPlaylistsWait(last)
        last.waiting.forget(last.waiting.read()!!.id)
        assertNull(last.waiting.read())
        assertEquals(emptyList<Any>(), kit.folders())
        assertNull(kit.nextStart("later").waiting.read())
    }

    @Test
    fun `an end that nobody saw is told by the next process`() {
        first.startAndRun()
        assertEquals(songsBack, kit.nextStart().end)
    }

    @Test
    fun `the process ends at any step - whole songs only, no playlists wait, and starting again brings the rest`() {
        var step = 1
        while (true) {
            kit.reset()
            kit.restartSteps()
            val closed = kit.Process("closed $step")
            assertTrue(closed.jobs.start(closed.order()))
            // The jobs log every error of their work, so one of this test must get past them.
            var failure: Throwable? = null
            kit.storage.steps.stopAt(step) {
                failure = runCatching {
                    // What the next process finds: the closed one gets no further than this.
                    val next = kit.nextStart("after $step")
                    assertEquals("Step $step", SongRestoreState.Ended(SongRestoreEnding.CutOff, null), next.end)
                    assertNull("Step $step", next.waiting.read())
                    assertEquals("Step $step", 0, kit.folders().size)
                    kit.newSongs()
                    next.startAndRun()
                    assertEquals("Step $step", songsBack, next.end)
                    assertEquals("Step $step", both, kit.newSongs())
                    assertPlaylistsWait(next, "Step $step")
                }.exceptionOrNull()
                throw AppClosed()
            }
            closed.jobs.runWaiting { false }
            failure?.let { throw it }
            if (!kit.storage.steps.wasReached) break
            step++
        }
        assertTrue("Only $step steps", step > 30)
    }

    @Test
    fun `the process ends between the note and the end - the songs are back`() {
        first.jobs.start(first.order())
        val running = first.jobs.state.value
        first.jobs.runWaiting { false }
        // What the disk said at that moment.
        SongRestoreStateNote(kit.app).write(running)
        val next = kit.nextStart()
        assertEquals(songsBack, next.end)
        assertPlaylistsWait(next)
    }

    @Test
    fun `the process ends before the worker came - it was cut off, once`() {
        first.jobs.start(first.order())
        val next = kit.Process("next")
        next.jobs.runWaiting { false }
        assertEquals(SongRestoreState.Ended(SongRestoreEnding.CutOff, null), next.end)
        next.jobs.forgetEnd()
        assertNull(kit.nextStart("later").end)
        assertEquals(0, kit.folders().size)
    }

    @Test
    fun `a stop keeps whole songs, leaves no note, and starting again skips and still counts them`() {
        first.jobs.start(first.order())
        var isAsked = false
        // While the second song is written.
        first.jobs.runWaiting {
            if (!isAsked && kit.newSongs(ignoringHalf = true).size == 1) {
                isAsked = true
                first.jobs.stop()
            }
            false
        }
        assertEquals(SongRestoreState.Ended(SongRestoreEnding.Stopped, 1), first.end)
        assertEquals(1, kit.newSongs().size)
        assertNull(first.waiting.read())
        assertEquals(0, kit.folders().size)
        first.startAndRun()
        assertEquals(songsBack, first.end)
        assertPlaylistsWait(first)
        // The user's data is back, or not wanted: from now on they are songs of the user.
        first.waiting.forget(first.waiting.read()!!.id)
        first.startAndRun()
        assertEquals(SongRestoreState.Ended(SongRestoreEnding.SongsBack, 0), first.end)
    }

    @Test
    fun `stopped before its worker came, or by Android, it says which`() {
        first.jobs.start(first.order())
        first.jobs.stop()
        assertEquals(SongRestoreState.Ended(SongRestoreEnding.Stopped, 0), first.end)
        assertEquals(0, kit.folders().size)
        first.jobs.start(first.order())
        var asked = 0
        first.jobs.runWaiting { asked++ > 0 }
        assertEquals(SongRestoreState.Ended(SongRestoreEnding.CutOff, 0), first.end)
        assertNull(first.waiting.read())
    }

    @Test
    fun `an earlier restore waits until a later one brought all its songs back`() {
        first.startAndRun()
        val earlier = first.waiting.read()
        kit.freeBytes = SongFileRoom.SPARE_BYTES
        kit.zip = fullBackup(listOf("$PHONE/Music/three.mp3" to madeUpSong(5)))
        first.startAndRun()
        val noRoom = SongRestoreEnding.NoRoom(SongFileRoom.SPARE_BYTES + 300_000, SongFileRoom.SPARE_BYTES)
        assertEquals(SongRestoreState.Ended(noRoom, 0), first.end)
        assertEquals(earlier, kit.nextStart().waiting.read())
        kit.freeBytes = null
        first.startAndRun()
        val later = first.waiting.read()!!
        assertEquals(1, later.added)
        assertEquals(listOf(later.id), kit.folders().map { it.name })
    }

    @Test
    fun `songs that could not be read for the backup wait with the others, as left out`() {
        val unread = listOf("$PHONE/Music/three.mp3", "$PHONE/Music/four.mp3")
        val cardSong = "/storage/1A2B-3C4D/Music/three.mp3" to madeUpSong(5)
        kit.zip = fullBackup(listOf(cardSong), changeList = { list -> list.copy(leftOut = unread.map { LeftOutSong(it, "", MusicList.UNREADABLE) }) })
        fun outcomes(process: SongRestoreJobsKit.Process) = process.waiting.run { songs(read()!!.id, 0) }.map { it.outcome }
        fun never(file: String? = null) = SongOutcome.Missing(SongProblem.NEVER_IN_BACKUP, file)
        // The file at the first one's old path is the card's song, in every run.
        for (run in 1..2) {
            first.startAndRun()
            assertEquals(listOf(SongOutcome.Here(unread[0], isNew = true), never(), never()), outcomes(first))
            assertEquals(2, first.waiting.read()!!.leftOut)
        }
        kit.storage.addFile(unread[1], madeUpSong(6))
        first.startAndRun()
        assertEquals(never(unread[1]), outcomes(first)[2])
    }

    @Test
    fun `a backup that can't be read, and a restore that breaks off, leave no note`() {
        kit.zip = ByteArray(0)
        first.startAndRun()
        assertEquals(SongRestoreState.Ended(SongRestoreEnding.ZipGone, 0), first.end)
        first.restore = { _, _ -> throw OutOfMemoryError("made up") }
        first.startAndRun()
        assertTrue(first.end?.ending is SongRestoreEnding.Failed)
        assertNull(first.waiting.read())
        assertEquals(0, kit.folders().size)
    }

    @Test
    fun `a backup and a restore never overlap`() {
        val turn = FullBackupTurn()
        val backup = FullBackupJobsKit().Process("both", turn)
        val restore = kit.Process("both", turn)
        val refusedBackup = backup.order()
        val refusedRestore = restore.order()

        assertTrue(restore.jobs.start(restore.order()))
        assertFalse(backup.jobs.start(refusedBackup))
        var whileRunning: Boolean? = null
        restore.jobs.runWaiting { false.also { whileRunning = whileRunning ?: backup.jobs.start(refusedBackup) } }
        assertEquals(false, whileRunning)
        assertEquals(songsBack, restore.end)
        assertNull(backup.jobs.state.value)

        assertTrue(backup.jobs.start(refusedBackup))
        assertFalse(restore.jobs.start(refusedRestore))
        assertEquals("The end of the other kind stays", songsBack, restore.end)
        backup.run()
        assertTrue(backup.end is FullBackupEnd.Saved)
        assertTrue(restore.jobs.start(refusedRestore))
        restore.jobs.stop()
        assertTrue(backup.jobs.start(backup.order()))
    }

    @Test
    fun `every kind of end is read back as it was`() {
        val endings = listOf(
            SongRestoreEnding.SongsBack, SongRestoreEnding.NoRoom(5_000_000_000, 7), SongRestoreEnding.NoRoom(1, null),
            SongRestoreEnding.ZipGone, SongRestoreEnding.Stopped, SongRestoreEnding.CutOff, SongRestoreEnding.Failed("made up"),
        )
        for (state in endings.flatMap { listOf(SongRestoreState.Ended(it, 3), SongRestoreState.Ended(it, null)) }) {
            SongRestoreStateNote(kit.app).write(state)
            assertEquals(state, SongRestoreStateNote(kit.app).read())
        }
    }

    /** Its settings can't be written, as on a full phone. */
    private class FullPhone(base: Context) : ContextWrapper(base) {
        override fun getSharedPreferences(name: String, mode: Int): SharedPreferences {
            val real = super.getSharedPreferences(name, mode)
            return object : SharedPreferences by real {
                override fun edit(): SharedPreferences.Editor = Unwritten(real.edit())
            }
        }

        /** In memory it counts, as with the real one. */
        private class Unwritten(private val real: SharedPreferences.Editor) : SharedPreferences.Editor by real {
            override fun putString(key: String, value: String?) = apply { real.putString(key, value) }
            override fun remove(key: String) = apply { real.remove(key) }
            override fun commit(): Boolean = false.also { real.commit() }
        }
    }

    @Test
    fun `a restore that could not be forgotten says so, and still waits`() {
        first.startAndRun()
        val note = WaitingRestoreNote(FullPhone(kit.app), "first")
        val waiting = note.read()!!
        assertThrows(IOException::class.java) { note.forget(waiting.id) }
        assertEquals(waiting, note.read())
        assertPlaylistsWait(first)
    }
}
