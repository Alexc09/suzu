package dev.musicplayer.music_player.analysis.job

import android.app.Application
import android.app.Notification
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Looper
import androidx.startup.InitializationProvider
import androidx.test.core.app.ApplicationProvider
import androidx.work.CoroutineWorker
import androidx.work.ForegroundUpdater
import androidx.work.WorkerParameters
import androidx.work.testing.TestListenableWorkerBuilder
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.SettableFuture
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** WorkManager's service is played by the test: it shows the notifications of jobs that ended in an earlier process. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class StaleWorkNotificationsTest {
    private val app = ApplicationProvider.getApplicationContext<Application>()
    private val manager = app.getSystemService(NotificationManager::class.java)
    private val service = Intent().setComponent(ComponentName(app, "androidx.work.impl.foreground.SystemForegroundService"))

    private fun worker(updater: ForegroundUpdater) = TestListenableWorkerBuilder<IdleWorker>(app).setForegroundUpdater(updater).build()

    private val worker = worker { _, _, info ->
        manager.notify(info.notificationId, info.notification)
        Futures.immediateFuture(null)
    }

    private fun serviceShows(id: Int) =
        manager.notify(id, Notification.Builder(app, WorkNotification.CHANNEL_ID).setSmallIcon(android.R.drawable.ic_menu_save).setContentTitle("Old").build())

    private fun shown(id: Int): Notification? = shadowOf(manager).getNotification(id)

    private fun titleOf(id: Int) = shown(id)?.extras?.getCharSequence(Notification.EXTRA_TITLE)?.toString()

    private suspend fun WorkNotification.promote(worker: CoroutineWorker, title: String) =
        tryPromote(worker, plain = { it.setContentTitle("Plain") }) { it.setContentTitle(title) }

    private fun CoroutineScope.start(id: Int, title: String): Job = launch(Dispatchers.Default) {
        val notification = WorkNotification(app, id)
        launch { notification.keepRight(worker) }
        notification.promote(worker, title)
    }

    /** The service is stopped on the main thread, which is the test's own. */
    private suspend fun waitUntil(ms: Long, isTrue: () -> Boolean) = withTimeout(ms) {
        while (!isTrue()) {
            shadowOf(Looper.getMainLooper()).idle()
            delay(20)
        }
    }

    private suspend fun letPass(ms: Long) {
        repeat((ms / 20).toInt()) {
            shadowOf(Looper.getMainLooper()).idle()
            delay(20)
        }
    }

    private fun forgetStoppedServices() {
        while (shadowOf(app).nextStoppedService != null) Unit
    }

    private fun stoppedService(): ComponentName? = shadowOf(app).nextStoppedService?.component

    @Test
    fun `old notifications of ended jobs go while the analysis runs, and its own stays with its numbers`() = runBlocking {
        val analysis = start(WorkNotification.LIBRARY_ID, "600 of 1200")
        waitUntil(5_000) { titleOf(WorkNotification.LIBRARY_ID) == "600 of 1200" }
        forgetStoppedServices()
        serviceShows(WorkNotification.SONG_FILE_ID)
        serviceShows(WorkNotification.CHORDS_ID)
        waitUntil(3_000) { shown(WorkNotification.SONG_FILE_ID) == null && shown(WorkNotification.CHORDS_ID) == null }
        // As when Android ignored the first cancel.
        serviceShows(WorkNotification.SONG_FILE_ID)
        letPass(6_500)
        assertNull(shown(WorkNotification.SONG_FILE_ID))
        assertEquals("600 of 1200", titleOf(WorkNotification.LIBRARY_ID))
        assertNull("the analysis needs the service", stoppedService())
        analysis.cancelAndJoin()
    }

    @Test
    fun `after the last job ended an old notification goes and the service is stopped`() = runBlocking {
        val analysis = start(WorkNotification.LIBRARY_ID, "1 of 2")
        waitUntil(5_000) { titleOf(WorkNotification.LIBRARY_ID) == "1 of 2" }
        analysis.cancelAndJoin()
        forgetStoppedServices()
        serviceShows(WorkNotification.SONG_FILE_ID)
        waitUntil(3_000) { shown(WorkNotification.SONG_FILE_ID) == null }
        var stopped: ComponentName? = null
        waitUntil(8_000) { stoppedService()?.also { stopped = it } != null }
        assertEquals(service.component, stopped)
    }

    @Test
    fun `in a new process without a job the old notification goes and the service is stopped`() = runBlocking {
        forgetStoppedServices()
        serviceShows(WorkNotification.LIBRARY_ID)
        StaleWorkNotifications.removeSoon(app, listOf(50, 50))
        var stopped: ComponentName? = null
        waitUntil(5_000) { stoppedService()?.also { stopped = it } != null }
        assertEquals(service.component, stopped)
        waitUntil(5_000) { shown(WorkNotification.LIBRARY_ID) == null }
    }

    @Test
    fun `a job that is just asking for the foreground keeps its notification and the service`() = runBlocking {
        forgetStoppedServices()
        val answer = SettableFuture.create<Void?>()
        val slow = worker { _, _, info ->
            manager.notify(info.notificationId, info.notification)
            answer
        }
        val saving = launch(Dispatchers.Default) {
            WorkNotification(app, WorkNotification.SONG_FILE_ID).promote(slow, "37%")
            delay(60_000)
        }
        waitUntil(5_000) { titleOf(WorkNotification.SONG_FILE_ID) == "Plain" }
        StaleWorkNotifications.removeSoon(app, listOf(0))
        letPass(500)
        assertEquals("Plain", titleOf(WorkNotification.SONG_FILE_ID))
        assertNull(stoppedService())

        answer.set(null)
        waitUntil(5_000) { titleOf(WorkNotification.SONG_FILE_ID) == "37%" }
        StaleWorkNotifications.removeSoon(app, listOf(0, 0, 0))
        letPass(500)
        assertEquals("37%", titleOf(WorkNotification.SONG_FILE_ID))
        assertNull(stoppedService())
        saving.cancelAndJoin()
    }

    @Test
    fun `each start of the app's process looks for them`() {
        val provider = app.packageManager.getProviderInfo(ComponentName(app, InitializationProvider::class.java), PackageManager.GET_META_DATA)
        assertNotNull(provider.metaData)
        assertTrue(provider.metaData.containsKey(StaleWorkNotifications.AtProcessStart::class.java.name))
    }

    class IdleWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
        override suspend fun doWork() = Result.success()
    }
}
