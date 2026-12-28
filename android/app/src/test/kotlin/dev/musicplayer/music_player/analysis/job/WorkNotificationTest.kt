package dev.musicplayer.music_player.analysis.job

import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import androidx.work.CoroutineWorker
import androidx.work.ForegroundUpdater
import androidx.work.WorkerParameters
import androidx.work.testing.TestListenableWorkerBuilder
import com.google.common.util.concurrent.Futures
import dev.musicplayer.music_player.analysis.chords.ChordJobState
import dev.musicplayer.music_player.analysis.chords.ChordJobStatus
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.ChordNotification
import dev.musicplayer.music_player.analysis.chords.ChordRun
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsNotification
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsSong
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsState
import dev.musicplayer.music_player.fullbackup.FullBackupNotification
import dev.musicplayer.music_player.fullbackup.FullBackupState
import dev.musicplayer.music_player.songfile.SongFileNotification
import dev.musicplayer.music_player.songfile.SongFileState
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** WorkManager is played by the test: it knows only the notification that a job gave it first. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class WorkNotificationTest {
    private val app = ApplicationProvider.getApplicationContext<Context>()
    private val manager = app.getSystemService(NotificationManager::class.java)
    private val given = LinkedHashMap<Int, Notification>()
    private var timesGiven = 0

    private val worker = TestListenableWorkerBuilder<IdleWorker>(app).setForegroundUpdater(
        ForegroundUpdater { _, _, info ->
            timesGiven++
            given[info.notificationId] = info.notification
            manager.notify(info.notificationId, info.notification)
            Futures.immediateFuture(null)
        },
    ).build()

    private fun workManagerShowsAgain(id: Int) = manager.notify(id, given.getValue(id))

    private fun titleOf(id: Int) = shadowOf(manager).getNotification(id).extras.getCharSequence(Notification.EXTRA_TITLE).toString()

    @Test
    fun `the newest words come back after another job starts or ends`() = runBlocking(Dispatchers.Default) {
        val analysis = WorkNotification(app, WorkNotification.LIBRARY_ID)
        val chords = WorkNotification(app, WorkNotification.CHORDS_ID)
        val keepingAnalysis = launch { analysis.keepRight(worker) }
        val keepingChords = launch { chords.keepRight(worker) }
        delay(100)
        analysis.tryPromote(worker, plain = { it.setContentTitle("Songs") }) { it.setContentTitle("0 of 1200") }
        analysis.tryPromote(worker, plain = { it.setContentTitle("Songs") }) { it.setContentTitle("600 of 1200") }
        assertEquals("600 of 1200", titleOf(WorkNotification.LIBRARY_ID))

        chords.tryPromote(worker, plain = { it.setContentTitle("Chords") }) { it.setContentTitle("1 of 2") }
        workManagerShowsAgain(WorkNotification.LIBRARY_ID)
        withTimeout(5_000) { while (titleOf(WorkNotification.LIBRARY_ID) != "600 of 1200") delay(20) }
        delay(6_500) // The last of the tries is over.

        keepingChords.cancelAndJoin()
        workManagerShowsAgain(WorkNotification.LIBRARY_ID)
        withTimeout(5_000) { while (titleOf(WorkNotification.LIBRARY_ID) != "600 of 1200") delay(20) }
        keepingAnalysis.cancelAndJoin()
        assertEquals("each job gives WorkManager one", 2, timesGiven)
    }

    private class Job(val id: Int, val plainTitle: String, val title: String, val promote: suspend () -> Unit, val keepRight: suspend () -> Unit)

    /** The five jobs with their own words, each in the middle of its run. */
    private fun jobs(): List<Job> {
        val songs = AnalysisJobPlan.finished(AnalysisJobPlan.add(AnalysisJobState(), listOf(1L, 2L, 3L, 4L, 5L), emptySet(), onlyWhileCharging = false), 1L, hasFailed = false)
        val analysis = AnalysisNotification(app)
        val song = ChordJobStatus(7, "Paper Lanterns", ChordModel.DETAILED, ChordJobState.RUNNING, percent = 40)
        val chords = ChordNotification(app)
        val library = LibraryChordsNotification(app)
        val all = LibraryChordsNotification.lookOf(LibraryChordsState(pending = listOf(2L, 3L, 4L).map { LibraryChordsSong(it, durationMs = 180_000) }, doneCount = 1), isAfterSongAnalysis = false)!!
        val songFile = SongFileNotification(app)
        val saving = SongFileState.Running(7, "Song", "Song.mp3", treeUri = null, withEqualizer = false, percent = 37)
        val fullBackup = FullBackupNotification(app)
        val backingUp = FullBackupState.Running(Uri.EMPTY, songsDone = 1, songCount = 3, percent = 37, isWriting = true)
        return listOf(
            Job(WorkNotification.LIBRARY_ID, "Analysing songs", "20% · 1 of 5 songs", { analysis.tryPromote(worker, songs) { null } }, { analysis.keepRight(worker) }),
            Job(
                WorkNotification.CHORDS_ID, "Analysing chords with Detailed.", "40% · Paper Lanterns",
                { chords.tryPromote(worker, ChordNotification.lookOf(ChordRun(listOf(song), done = 0))!!) }, { chords.keepRight(worker) },
            ),
            Job(WorkNotification.LIBRARY_CHORDS_ID, "Analysing chords with Fast.", "25% · 1 of 4 songs", { library.tryPromote(worker, all) }, { library.keepRight(worker) }),
            Job(
                WorkNotification.SONG_FILE_ID, "Saving “Song.mp3”", "Saving “Song.mp3” · 37%",
                { songFile.tryPromote(worker, SongFileNotification.lookOf(saving)!!) }, { songFile.keepRight(worker) },
            ),
            Job(
                WorkNotification.FULL_BACKUP_ID, "Backing up your songs", "Backing up your songs · 37%",
                { fullBackup.tryPromote(worker, FullBackupNotification.lookOf(backingUp)!!) }, { fullBackup.keepRight(worker) },
            ),
        )
    }

    @Test
    fun `WorkManager gets no number that can become old, and the one with the numbers follows at once`() = runBlocking {
        for (job in jobs()) {
            job.promote()
            val extras = given.getValue(job.id).extras
            assertEquals(job.plainTitle, extras.getCharSequence(Notification.EXTRA_TITLE).toString())
            assertNull(job.plainTitle, extras.getCharSequence(Notification.EXTRA_TEXT))
            assertNull(job.plainTitle, extras.getCharSequence(Notification.EXTRA_BIG_TEXT))
            assertEquals(job.plainTitle, 0, extras.getInt(Notification.EXTRA_PROGRESS))
            assertTrue(job.plainTitle, extras.getBoolean(Notification.EXTRA_PROGRESS_INDETERMINATE))
            assertEquals(job.title, titleOf(job.id))
        }
        assertEquals("each job gives WorkManager one", 5, timesGiven)
    }

    @Test
    fun `several songs, WorkManager gets no line of one of them`() = runBlocking {
        val songs = listOf(1L, 2L).map { ChordJobStatus(it, "Song $it", ChordModel.FAST, ChordJobState.WAITING, percent = 0) }
        ChordNotification(app).tryPromote(worker, ChordNotification.lookOf(ChordRun(songs, done = 1))!!)
        val extras = given.getValue(WorkNotification.CHORDS_ID).extras
        assertEquals("Analysing chords with Fast.", extras.getCharSequence(Notification.EXTRA_TITLE).toString())
        assertNull(extras.getCharSequence(Notification.EXTRA_TEXT))
        assertNull(extras.getCharSequence(Notification.EXTRA_BIG_TEXT))
    }

    /** The worker's two coroutines start on several threads, so either may be first. */
    @Test
    fun `at the start of a run the numbers come back after WorkManager's own, whichever part of the worker was first`() = runBlocking(Dispatchers.Default) {
        for (isKeptFirst in listOf(true, false)) {
            for (job in jobs()) {
                val early = if (isKeptFirst) launch { job.keepRight() }.also { delay(100) } else null
                job.promote()
                val keeping = early ?: launch { job.keepRight() }
                delay(100)
                workManagerShowsAgain(job.id)
                assertEquals(job.plainTitle, titleOf(job.id))
                withTimeout(1_000) { while (titleOf(job.id) != job.title) delay(20) }
                keeping.cancelAndJoin()
            }
        }
    }

    @Test
    fun `the numbers of each job stand after a job of another kind started`() = runBlocking(Dispatchers.Default) {
        val jobs = jobs()
        val keeping = jobs.map { job -> launch { job.keepRight() } }
        delay(100)
        for (job in jobs) {
            job.promote()
            given.keys.toList().forEach(::workManagerShowsAgain)
        }
        withTimeout(1_500) { while (jobs.any { titleOf(it.id) != it.title }) delay(20) }
        keeping.forEach { it.cancelAndJoin() }
    }

    class IdleWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
        override suspend fun doWork() = Result.success()
    }
}
