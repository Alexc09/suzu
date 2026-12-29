package dev.musicplayer.music_player.fullbackup

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.pm.ServiceInfo
import androidx.core.app.NotificationCompat
import androidx.work.ForegroundInfo
import androidx.work.ForegroundUpdater
import androidx.work.ListenableWorker
import androidx.work.WorkerFactory
import androidx.work.WorkerParameters
import androidx.work.testing.TestListenableWorkerBuilder
import com.google.common.util.concurrent.Futures
import dev.musicplayer.music_player.analysis.job.StringsXml.textOf
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.songfile.FakePickedFolder
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** The work in front, and its notification. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FullBackupWorkerTest {
    private val kit = FullBackupJobsKit()
    private val process = kit.Process("first")
    private val isShown = CountDownLatch(1)
    @Volatile private var shown: ForegroundInfo? = null

    private val worker = TestListenableWorkerBuilder<FullBackupWorker>(kit.app)
        .setForegroundUpdater(
            ForegroundUpdater { _, _, info: ForegroundInfo ->
                shown = info
                isShown.countDown()
                Futures.immediateFuture(null)
            },
        )
        .setWorkerFactory(object : WorkerFactory() {
            override fun createWorker(appContext: Context, workerClassName: String, workerParameters: WorkerParameters): ListenableWorker =
                FullBackupWorker(appContext, workerParameters, process.jobs)
        })
        .build()

    private fun result(): ListenableWorker.Result = worker.startWork().get(20, TimeUnit.SECONDS)

    @Test
    fun `it is a dataSync service in front while it saves`() {
        kit.onStep = { assertTrue("The notification did not come", isShown.await(5, TimeUnit.SECONDS)) }
        process.jobs.start(process.order())
        assertEquals(ListenableWorker.Result.success(), result())
        assertTrue("${process.end}", process.end is FullBackupEnd.Saved)
        assertEquals(WorkNotification.FULL_BACKUP_ID, shown?.notificationId)
        assertEquals(ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC, shown?.foregroundServiceType)
    }

    @Test
    fun `a restore of songs runs in front in the same way`() {
        val restores = SongRestoreJobsKit().apply { reset() }.Process("first")
        restores.restore = { _, _ ->
            assertTrue("The notification did not come", isShown.await(5, TimeUnit.SECONDS))
            SongRestoreEnd(emptyList(), RestoreStop.Failed("made up"))
        }
        restores.jobs.start(restores.order())
        val worker = TestListenableWorkerBuilder<SongRestoreWorker>(kit.app)
            .setForegroundUpdater { _, _, info ->
                shown = info
                isShown.countDown()
                Futures.immediateFuture(null)
            }
            .setWorkerFactory(object : WorkerFactory() {
                override fun createWorker(appContext: Context, workerClassName: String, workerParameters: WorkerParameters): ListenableWorker =
                    SongRestoreWorker(appContext, workerParameters, restores.jobs)
            })
            .build()
        assertEquals(ListenableWorker.Result.success(), worker.startWork().get(20, TimeUnit.SECONDS))
        assertTrue(restores.end?.ending is SongRestoreEnding.Failed)
        assertEquals("Bringing back your songs", shown?.notification?.extras?.getCharSequence(Notification.EXTRA_TITLE).toString())
        assertEquals(ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC, shown?.foregroundServiceType)
    }

    @Test
    fun `started again in a new process it cleans up and ends well, without a notification`() {
        val closed = kit.Process("closed")
        closed.jobs.start(closed.order())
        assertEquals(1, kit.smallZips())
        assertEquals(ListenableWorker.Result.success(), result())
        assertEquals(FullBackupEnd.CutOff(null), process.end)
        assertEquals(0, kit.smallZips())
        assertNull(shown)
    }

    private fun running(percent: Int) = FullBackupState.Running(FakePickedFolder.TREE, 1, 3, percent, isWriting = true)

    @Test
    fun `the notification has the percent, and nothing to show after the end`() {
        val look = FullBackupNotification.lookOf(running(37))
        assertEquals("Backing up your songs · 37%", textOf(look?.title))
        assertEquals("Backing up your songs", textOf(look?.plain))
        val restoring = FullBackupNotification.lookOf(SongRestoreState.Running("id", 1, 3, 42))
        assertEquals("Bringing back your songs · 42%", textOf(restoring?.title))
        assertEquals("Bringing back your songs", textOf(restoring?.plain))
        assertNull(FullBackupNotification.lookOf(null))
        assertNull(FullBackupNotification.lookOf(SongRestoreState.Ended(SongRestoreEnding.Stopped, 0)))
        assertNull(FullBackupNotification.lookOf(FullBackupState.Ended(null, FullBackupEnd.Stopped)))
    }

    @Test
    fun `its button reaches the app's own receiver, which other apps can't reach`() {
        val stop = FullBackupNotification.stopIntent(kit.app)
        val notification: Notification =
            FullBackupNotification.fill(NotificationCompat.Builder(kit.app, "test"), "Title", 37, "Stop it", stop).build()
        assertEquals(37, notification.extras.getInt(Notification.EXTRA_PROGRESS))
        val action = notification.actions.single()
        assertEquals("Stop it", action.title)
        val intent = shadowOf(action.actionIntent)
        assertTrue(intent.isBroadcast)
        assertEquals(ComponentName(kit.app, FullBackupStopReceiver::class.java), intent.savedIntent.component)
        // Robolectric gets no manifest here.
        val entry = Regex("""<receiver\s+android:name="\.fullbackup\.FullBackupStopReceiver"\s+android:exported="false"""")
        assertTrue(File("src/main/AndroidManifest.xml").readText().contains(entry))
    }

    @Test
    fun `every language of the app has its words`() {
        val languages = File("src/main/res").listFiles().orEmpty().map { File(it, "strings.xml") }.filter { it.exists() }
        assertTrue("$languages", languages.size > 10)
        for (file in languages) {
            val text = file.readText()
            val names = listOf("title", "title_no_percent", "stop").map { "full_backup_notification_$it" } +
                listOf("title", "title_no_percent").map { "song_restore_notification_$it" }
            for (name in names) assertTrue("$file $name", """<string name="$name">""" in text)
        }
    }
}
