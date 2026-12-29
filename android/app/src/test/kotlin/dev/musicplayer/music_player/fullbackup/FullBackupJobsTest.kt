package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.songfile.FakePickedFolder
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FullBackupJobsTest {
    private val kit = FullBackupJobsKit()
    private val first = kit.Process("first")

    /** Nothing of the closed app runs any more. */
    private class AppClosed : Error()

    private fun nextStart(run: String = "next") = kit.Process(run).apply { jobs.tellOfEarlierRun() }

    private fun assertNothingIsLeft(where: String = "") {
        assertEquals(where, emptySet<String>(), kit.names())
        assertEquals(where, 0, kit.smallZips())
    }

    @Test
    fun `a backup runs and its end stays, also in the next process, until it was seen`() {
        assertTrue(first.jobs.start(first.order()))
        assertEquals(FullBackupState.Running(FakePickedFolder.TREE, 0, 3, 0, isWriting = false), first.jobs.state.value)
        first.run()
        val saved = first.end as FullBackupEnd.Saved
        assertEquals(setOf(saved.fileName), kit.names())
        assertEquals(3, saved.songCount)

        val next = nextStart()
        assertEquals(first.jobs.state.value, next.jobs.state.value)
        next.jobs.forgetEnd()
        assertNull(next.jobs.state.value)
        assertNull(nextStart("third").jobs.state.value)
        assertEquals(setOf(saved.fileName), kit.names())
    }

    @Test
    fun `a second start is refused while one waits or runs, and allowed after it`() {
        val refused = first.order()
        first.jobs.start(first.order())
        assertFalse(first.jobs.start(refused))
        var whileRunning: Boolean? = null
        kit.onStep = { whileRunning = whileRunning ?: first.jobs.start(refused) }
        first.run()
        assertEquals(false, whileRunning)
        assertEquals(1, first.scheduled)
        assertTrue("Its small backup is not touched", refused.request.smallZip.exists())
        assertTrue(first.jobs.start(refused))
        first.run()
        assertTrue(first.end is FullBackupEnd.Saved)
        assertEquals(2, kit.names().size)
    }

    @Test
    fun `a stop by the user at any moment deletes the half file`() {
        var step = 1
        while (true) {
            var count = 0
            kit.onStep = { if (++count == step) first.jobs.stop() }
            first.jobs.start(first.order())
            first.run()
            if (count < step) break
            assertEquals("Step $step", FullBackupEnd.Stopped, first.end)
            assertNothingIsLeft("Step $step")
            step++
        }
        assertTrue("Only $step steps", step > 6)
        assertTrue(first.end is FullBackupEnd.Saved)
    }

    @Test
    fun `one that waits for its worker is stopped at once`() {
        first.jobs.start(first.order())
        first.jobs.stop()
        assertEquals(FullBackupEnd.Stopped, first.end)
        first.run()
        assertEquals(FullBackupEnd.Stopped, first.end)
        assertNothingIsLeft()
        assertEquals("not cut off", FullBackupEnd.Stopped, nextStart().end)
    }

    @Test
    fun `stopped by Android it was cut off, which is told once`() {
        first.jobs.start(first.order())
        var isStopped = false
        kit.onStep = { isStopped = true }
        first.jobs.runWaiting { isStopped }
        assertEquals(FullBackupEnd.CutOff(null), first.end)
        assertNothingIsLeft()
        // The worker comes again, and the app is opened later.
        first.run()
        val next = nextStart()
        assertEquals(FullBackupEnd.CutOff(null), next.end)
        next.jobs.forgetEnd()
        assertNull(nextStart("third").end)
    }

    @Test
    fun `stopped by Android before it began it waits for the next worker`() {
        first.jobs.start(first.order())
        first.jobs.runWaiting { true }
        assertTrue(first.jobs.state.value is FullBackupState.Running)
        first.run()
        assertTrue(first.end is FullBackupEnd.Saved)
    }

    @Test
    fun `the process ends at any step - the next start cleans up and tells it once, or the backup is whole`() {
        var step = 1
        var told = 0
        while (true) {
            kit.names().forEach { name -> kit.folder.deleteForTest(name) }
            val closed = kit.Process("closed $step")
            closed.jobs.start(closed.order())
            var found: FullBackupEnd? = null
            var left = emptySet<String>()
            kit.folder.steps.stopAt(step) {
                // What the next process finds: the closed one gets no further than this.
                val next = nextStart("after $step")
                found = next.end
                left = kit.names()
                assertEquals("Step $step", 0, kit.smallZips())
                next.jobs.forgetEnd()
                assertNull("Step $step, told again", nextStart("later $step").end)
                throw AppClosed()
            }
            closed.run()
            if (!kit.folder.steps.wasReached) break
            if (left.isEmpty()) {
                assertTrue("Step $step, $found", found is FullBackupEnd.CutOff)
                told++
            } else {
                assertTrue("Step $step, $left", left.single().startsWith("full-backup-"))
                assertNull("Step $step", found)
            }
            closed.jobs.forgetEnd()
            step++
        }
        assertTrue("Only $told", told > 10)
    }

    @Test
    fun `the process ends before the worker came - told once, too`() {
        first.jobs.start(first.order())
        val next = kit.Process("next")
        // The worker that WorkManager starts again finds nothing to do, and looks back.
        next.run()
        assertEquals(FullBackupEnd.CutOff(null), next.end)
        assertNothingIsLeft()
        next.jobs.tellOfEarlierRun()
        next.jobs.forgetEnd()
        next.jobs.tellOfEarlierRun()
        assertNull(next.end)
    }

    @Test
    fun `a new backup started before the look back is not disturbed by it`() {
        first.jobs.start(first.order())
        val next = kit.Process("next")
        next.jobs.start(next.order())
        next.jobs.tellOfEarlierRun()
        assertTrue(next.jobs.state.value is FullBackupState.Running)
        next.run()
        assertTrue(next.end is FullBackupEnd.Saved)
    }

    @Test
    fun `nobody will work on it, or the work breaks off - it has failed and the next one can start`() {
        first.scheduleError = IllegalStateException("made up")
        first.jobs.start(first.order())
        assertTrue(first.end is FullBackupEnd.Failed)
        assertNothingIsLeft()
        first.scheduleError = null
        kit.save = { _, _ -> throw OutOfMemoryError("made up") }
        assertTrue(first.jobs.start(first.order()))
        first.run()
        assertTrue(first.end is FullBackupEnd.Failed)
        assertNothingIsLeft()
        kit.save = null
        assertTrue(first.jobs.start(first.order()))
    }

    @Test
    fun `every kind of end is read back as it was`() {
        val leftOut = listOf(LeftOutSong("/storage/emulated/0/Music/a.mp3", "“A”", "EIO"), LeftOutSong("b", "", ""))
        val ends = listOf(
            FullBackupEnd.Saved("full-backup.zip", 3, 5_000_000_000, leftOut),
            FullBackupEnd.NoRoom(5_000_000_000, 7),
            FullBackupEnd.NoRoom(1, null),
            FullBackupEnd.CardLimit(5_000_000_000),
            FullBackupEnd.FolderGone,
            FullBackupEnd.NoSongReadable(leftOut),
            FullBackupEnd.Stopped,
            FullBackupEnd.CutOff("full-backup.zip"),
            FullBackupEnd.CutOff(null),
            FullBackupEnd.Failed("made up"),
        )
        for (end in ends) {
            for (treeUri in listOf(FakePickedFolder.TREE, null)) {
                val state = FullBackupState.Ended(treeUri, end)
                FullBackupStateNote(kit.app).write(state)
                assertEquals(state, FullBackupStateNote(kit.app).read())
            }
        }
    }

    @Test
    fun `the progress of many large songs comes in few steps`() {
        val songBytes = 60_000_000_000
        val steps = ArrayList<Pair<Int, Int>>()
        val progress = FullBackupProgress(songCount = 10_000, songBytes) { done, percent -> steps += done to percent }
        for (part in 0L..100_000L) progress.report((part / 10).toInt(), songBytes / 100_000 * part)
        assertEquals(0 to 0, steps.first())
        assertEquals(10_000 to 100, steps.last())
        assertEquals(FullBackupProgress.MAX_STEPS + 1, steps.size)
    }

    @Test
    fun `songs of unknown size count by their number`() {
        val percents = ArrayList<Int>()
        val progress = FullBackupProgress(songCount = 4, songBytes = 0) { _, percent -> percents += percent }
        for (done in 0..4) progress.report(done, copiedBytes = done * 1_000L)
        assertEquals(listOf(0, 24, 50, 74, 100), percents)
    }
}
