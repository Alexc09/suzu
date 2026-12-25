package dev.musicplayer.music_player.analysis.job

import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import androidx.test.core.app.ApplicationProvider
import androidx.work.CoroutineWorker
import androidx.work.ForegroundUpdater
import androidx.work.WorkerParameters
import androidx.work.testing.TestListenableWorkerBuilder
import com.google.common.util.concurrent.Futures
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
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
        analysis.tryPromote(worker) { it.setContentTitle("0 of 1200") }
        analysis.tryPromote(worker) { it.setContentTitle("600 of 1200") }
        assertEquals("600 of 1200", titleOf(WorkNotification.LIBRARY_ID))

        chords.tryPromote(worker) { it.setContentTitle("Chords") }
        workManagerShowsAgain(WorkNotification.LIBRARY_ID)
        withTimeout(5_000) { while (titleOf(WorkNotification.LIBRARY_ID) != "600 of 1200") delay(20) }
        delay(6_500) // The last of the tries is over.

        keepingChords.cancelAndJoin()
        workManagerShowsAgain(WorkNotification.LIBRARY_ID)
        withTimeout(5_000) { while (titleOf(WorkNotification.LIBRARY_ID) != "600 of 1200") delay(20) }
        keepingAnalysis.cancelAndJoin()
        assertEquals("each job gives WorkManager one", 2, timesGiven)
    }

    class IdleWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
        override suspend fun doWork() = Result.success()
    }
}
