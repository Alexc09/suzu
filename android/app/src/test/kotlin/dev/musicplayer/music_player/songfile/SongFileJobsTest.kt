package dev.musicplayer.music_player.songfile

import android.database.sqlite.SQLiteFullException
import android.net.Uri
import dev.musicplayer.music_player.songfile.MakerKit.Companion.NAME
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.MADE
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.SONG_ID
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.TITLE
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.failed
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.order
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.running
import dev.musicplayer.music_player.songfile.SongFileJobsKit.Companion.saved
import java.io.IOException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongFileJobsTest {
    private val kit = SongFileJobsKit()
    private val jobs = kit.jobs
    private val state get() = jobs.state.value

    private val cancelled = SongFileState.Cancelled(SONG_ID, TITLE, NAME, treeUri = null, withEqualizer = false)
    private fun failedState(problem: SongFileProblem, onlyCopies: Boolean) =
        SongFileState.Failed(SONG_ID, TITLE, NAME, treeUri = null, withEqualizer = false, problem, onlyCopies)

    @Test
    fun `a save goes from waiting to saved, and its end stays readable`() {
        assertNull(state)
        assertEquals(SongFileStart.Started, kit.start())
        assertEquals(running(0), state)
        assertEquals(1, kit.scheduled)

        kit.run()

        assertEquals(SongFileState.Saved(SONG_ID, TITLE, NAME, treeUri = null, withEqualizer = false, saved().file, setOf(SongFileTagPart.TITLE)), state)
        assertEquals(listOf("clean up", "save $NAME"), kit.calls)
    }

    @Test
    fun `another save is refused while one waits or runs, and it says which`() {
        kit.start()
        assertEquals(SongFileStart.Busy(running(0)), kit.start(songId = 8, fileName = "Other.mp3"))
        kit.work = { _, onProgress ->
            onProgress(40)
            assertEquals(SongFileStart.Busy(running(40)), kit.start(songId = 8, fileName = "Other.mp3"))
            assertEquals(SongFileStart.Busy(running(40)), jobs.tryAgain("Other.mp3", null))
            // A second worker finds nothing to do.
            kit.run()
            saved()
        }
        kit.run()
        assertEquals(1, kit.scheduled)
        assertEquals(1, kit.calls.count { it.startsWith("save") })

        assertEquals(SongFileStart.Started, kit.start(songId = 8, fileName = "Other.mp3"))
    }

    @Test
    fun `the state follows the progress, also without a percent`() {
        val seen = ArrayList<SongFileState?>()
        kit.work = { _, onProgress ->
            for (percent in listOf(null, 95, 100)) {
                onProgress(percent)
                seen += state
            }
            saved()
        }
        kit.start()
        kit.run()
        assertEquals(listOf(running(null), running(95), running(100)), seen)
    }

    @Test
    fun `a waiting save is cancelled at once and never begins`() {
        kit.start()
        jobs.cancel()
        assertEquals(cancelled, state)
        kit.run()
        assertEquals(cancelled, state)
        assertEquals(listOf("clean up"), kit.calls)
    }

    @Test
    fun `a save at work is cancelled when the maker has stopped`() {
        kit.work = { isCancelled, onProgress ->
            onProgress(20)
            assertFalse(isCancelled())
            jobs.cancel()
            assertTrue(isCancelled())
            assertEquals(running(20), state)
            SongFileOutcome.Cancelled
        }
        kit.start()
        kit.run()
        assertEquals(cancelled, state)
    }

    @Test
    fun `a cancel after the file has its name is too late`() {
        kit.work = { _, _ ->
            jobs.cancel()
            saved()
        }
        kit.start()
        kit.run()
        assertTrue(state is SongFileState.Saved)
    }

    @Test
    fun `a cancel is not kept for the next save`() {
        jobs.cancel()
        assertNull(state)
        kit.work = { isCancelled, _ -> if (isCancelled()) SongFileOutcome.Cancelled else saved() }
        kit.start()
        kit.run()
        jobs.cancel()
        assertTrue(state is SongFileState.Saved)
    }

    @Test
    fun `try again only copies the finished file, under the new name`() {
        kit.work = { _, _ -> failed(MADE, SongFileProblem.NAME_TAKEN) }
        kit.start()
        kit.run()
        assertEquals(failedState(SongFileProblem.NAME_TAKEN, onlyCopies = true), state)

        kit.work = { _, _ -> saved() }
        assertEquals(SongFileStart.Started, jobs.tryAgain("Song 2.mp3", null))
        assertEquals(running(0, "Song 2.mp3"), state)
        kit.run()
        assertTrue(state is SongFileState.Saved)
        assertEquals(listOf("clean up", "save $NAME", "clean up", "copy Song 2.mp3"), kit.calls)
        jobs.closed()
        assertFalse("The maker forgot it itself", kit.calls.any { it.startsWith("forget") })
    }

    @Test
    fun `try again makes the file anew when nothing was finished`() {
        kit.work = { _, _ -> failed(made = null) }
        kit.start()
        kit.run()
        assertEquals(failedState(SongFileProblem.NO_SPACE, onlyCopies = false), state)
        jobs.tryAgain(NAME, null)
        kit.run()
        assertEquals(2, kit.calls.count { it == "save $NAME" })
    }

    @Test
    fun `a save that no worker will come for has failed, and the next one may start`() {
        kit.scheduleError = SQLiteFullException()
        assertEquals(SongFileStart.Started, kit.start())
        assertEquals(failedState(SongFileProblem.NO_SPACE, onlyCopies = false), state)
        assertEquals(state, kit.noted)

        kit.scheduleError = IOException("made up")
        assertEquals(SongFileStart.Started, kit.start())
        assertEquals(failedState(SongFileProblem.WRITE_FAILED, onlyCopies = false), state)

        kit.scheduleError = null
        kit.work = { _, _ -> failed(MADE) }
        assertEquals(SongFileStart.Started, kit.start())
        kit.run()
        kit.scheduleError = SQLiteFullException()
        jobs.tryAgain(NAME, null)
        assertEquals("The finished file is kept", failedState(SongFileProblem.NO_SPACE, onlyCopies = true), state)
        kit.scheduleError = null
        jobs.tryAgain(NAME, null)
        kit.run()
        assertEquals("copy $NAME", kit.calls.last())
    }

    @Test
    fun `try again needs a failed save and the same ending`() {
        assertThrows(IllegalStateException::class.java) { jobs.tryAgain(NAME, null) }
        kit.work = { _, _ -> failed(MADE) }
        kit.start()
        kit.run()
        assertThrows(IllegalArgumentException::class.java) { jobs.tryAgain("Song.flac", null) }
        assertEquals("Still there to try", failedState(SongFileProblem.NO_SPACE, onlyCopies = true), state)
    }

    @Test
    fun `closed forgets the end and the finished file`() {
        kit.work = { _, _ -> failed(MADE) }
        kit.start()
        kit.run()
        jobs.closed()
        assertNull(state)
        assertEquals("forget $NAME", kit.calls.last())
        assertThrows(IllegalStateException::class.java) { jobs.tryAgain(NAME, null) }
        jobs.closed()
        assertEquals("Once", 1, kit.calls.count { it.startsWith("forget") })
    }

    @Test
    fun `an end is noted for the next process until the sheet or the app has told it`() {
        kit.start()
        assertNull("nothing while it waits", kit.noted)
        kit.run()
        assertTrue(kit.noted is SongFileState.Saved)
        assertEquals(state, kit.noted)

        val next = SongFileJobsKit(notedEnd = kit.noted)
        assertEquals("told again after the process ended", state, next.jobs.state.value)
        next.jobs.closed()
        assertNull(next.jobs.state.value)
        assertNull(next.noted)
    }

    @Test
    fun `a new save takes the place of a noted end`() {
        kit.start()
        kit.run()
        val next = SongFileJobsKit(notedEnd = kit.noted)
        next.start()
        assertNull(next.noted)
    }

    @Test
    fun `the note of an end keeps all of it, and only ends that are news`() {
        val context = RuntimeEnvironment.getApplication()
        val note = SongFileEndNote(context)
        kit.start()
        kit.run()
        val saved = state as SongFileState.Saved
        val picked = Uri.parse("content://com.android.externalstorage.documents/tree/primary%3ALive")
        for (end in listOf(
            saved,
            saved.copy(treeUri = picked, withEqualizer = true, file = saved.file.copy(mediaStoreId = null), missingTags = emptySet()),
            failedState(SongFileProblem.NO_SPACE, onlyCopies = false),
        )) {
            note.write(end)
            assertEquals(end, SongFileEndNote(context).read())
        }
        // The next start of the app deletes the finished copy, so another try begins anew.
        note.write(failedState(SongFileProblem.NO_SPACE, onlyCopies = true))
        assertEquals(failedState(SongFileProblem.NO_SPACE, onlyCopies = false), SongFileEndNote(context).read())
        for (old in listOf(null, cancelled)) {
            note.write(saved)
            note.write(old)
            assertNull(SongFileEndNote(context).read())
        }
    }

    @Test
    fun `a save at work goes on when the sheet closes`() {
        kit.work = { isCancelled, onProgress ->
            onProgress(30)
            jobs.closed()
            assertEquals(running(30), state)
            assertFalse(isCancelled())
            failed(MADE)
        }
        kit.start()
        jobs.closed()
        kit.run()
        assertEquals(failedState(SongFileProblem.NO_SPACE, onlyCopies = true), state)
    }

    @Test
    fun `the finished file goes when another song is saved, or when another try is cancelled before it begins`() {
        kit.work = { _, _ -> failed(MADE) }
        kit.start()
        kit.run()
        kit.start(fileName = "Other.mp3")
        kit.run()
        assertEquals(listOf("forget $NAME", "clean up", "save Other.mp3"), kit.calls.takeLast(3))

        jobs.tryAgain("Other.mp3", null)
        jobs.cancel()
        kit.run()
        assertEquals(listOf("forget $NAME", "clean up"), kit.calls.takeLast(2))
    }

    @Test
    fun `a save that Android stops has failed`() {
        var isStopped = false
        kit.work = { isCancelled, _ ->
            isStopped = true
            if (isCancelled()) SongFileOutcome.Cancelled else saved()
        }
        kit.start()
        jobs.runWaiting { isStopped }
        assertEquals(failedState(SongFileProblem.WRITE_FAILED, onlyCopies = false), state)
        // The worker that WorkManager starts again.
        kit.run()
        assertEquals(1, kit.calls.count { it.startsWith("save") })
    }

    @Test
    fun `a save that was not begun when Android stopped the worker waits for the next one`() {
        kit.start()
        jobs.runWaiting { true }
        assertEquals(running(0), state)
        kit.run()
        assertTrue(state is SongFileState.Saved)
    }

    @Test
    fun `without a save the worker only clears up`() {
        kit.run()
        assertNull(state)
        assertEquals(listOf("clean up"), kit.calls)
    }

    @Test
    fun `an unexpected error ends the save, and the next one can start`() {
        kit.work = { _, _ -> throw OutOfMemoryError("made up") }
        kit.start()
        kit.run()
        assertEquals(failedState(SongFileProblem.WRITE_FAILED, onlyCopies = false), state)
        kit.onCleanUp = { throw IllegalStateException("made up") }
        kit.work = { _, _ -> saved() }
        kit.start()
        kit.run()
        assertTrue(state is SongFileState.Saved)
    }

    /** With the real maker: made-up song and folders. */
    private fun realJobs(maker: MakerKit) = SongFileJobs(
        schedule = {},
        save = maker.maker::save,
        saveAgain = maker.maker::saveAgain,
        forget = maker.maker::forget,
        cleanUp = cleanup("this run")::cleanUp,
    )

    private fun cleanup(appRun: String): SongFileCleanup {
        val app = RuntimeEnvironment.getApplication()
        return SongFileCleanup(UnfinishedSongFiles(app, appRun), SongFileTargets(app.contentResolver, app.packageName)::of)
    }

    @Test
    fun `nothing is left of a real save that Android stops`() {
        val maker = MakerKit()
        var isStopped = false
        maker.song.onPieceRead = { if (it == 1) isStopped = true }
        val real = realJobs(maker)
        real.start(order(), SONG_ID, TITLE)
        real.runWaiting { isStopped }
        assertEquals(failedState(SongFileProblem.WRITE_FAILED, onlyCopies = false), real.state.value)
        assertEquals(emptySet<String>(), maker.files().keys)
        assertEquals(emptyList<String>(), maker.ownLeftovers())
    }

    @Test
    fun `a real copy that fails is kept for another try and gone after closing`() {
        val maker = MakerKit()
        maker.onPublisherSync = { throw java.io.IOException("made up") }
        val real = realJobs(maker)
        real.start(order(), SONG_ID, TITLE)
        real.runWaiting { false }
        assertEquals(true, (real.state.value as SongFileState.Failed).onlyCopies)
        assertEquals(1, maker.unfinished.privateFolder.list()!!.size)
        real.closed()
        assertEquals(emptyList<String>(), maker.ownLeftovers())
    }

    @Test
    fun `after a kill the worker clears up, and the name is told once`() {
        val maker = MakerKit()
        // What a killed app leaves: its note and the half file in its own folder.
        val old = UnfinishedSongFiles(RuntimeEnvironment.getApplication(), appRun = "the killed run")
        val half = old.privateFile(old.begin(NAME, treeUri = null)).apply { writeText("half") }

        val real = realJobs(maker)
        real.runWaiting { false }

        assertNull(real.state.value)
        assertFalse(half.exists())
        assertEquals(NAME, cleanup("this run").takeInterrupted())
        assertNull(cleanup("this run").takeInterrupted())
        assertEquals(emptyList<String>(), maker.ownLeftovers())
    }
}
