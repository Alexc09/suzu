package dev.musicplayer.music_player.analysis.job

import android.app.Application
import android.app.Notification
import android.app.NotificationManager
import android.app.Service
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Looper
import androidx.startup.InitializationProvider
import androidx.test.core.app.ApplicationProvider
import androidx.work.CoroutineWorker
import androidx.work.ForegroundInfo
import androidx.work.ForegroundUpdater
import androidx.work.WorkerParameters
import androidx.work.impl.StartStopToken
import androidx.work.impl.WorkManagerImpl
import androidx.work.impl.foreground.SystemForegroundDispatcher
import androidx.work.impl.foreground.SystemForegroundService
import androidx.work.impl.model.WorkGenerationalId
import androidx.work.testing.TestListenableWorkerBuilder
import androidx.work.testing.WorkManagerTestInitHelper
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.SettableFuture
import java.util.UUID
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.cancelAndJoin
import kotlinx.coroutines.coroutineScope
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
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.shadows.ShadowNotificationManager

/** As in Android, a notification that a service holds stays when the app cancels it. */
@Implements(NotificationManager::class)
class HoldingNotificationManager : ShadowNotificationManager() {
    private fun isHeld(id: Int) = getNotification(id).let { it != null && it.flags and Notification.FLAG_FOREGROUND_SERVICE != 0 }

    @Implementation
    override fun notify(tag: String?, id: Int, notification: Notification) {
        if (isHeld(id)) notification.flags = notification.flags or Notification.FLAG_FOREGROUND_SERVICE
        super.notify(tag, id, notification)
    }

    @Implementation
    override fun cancel(tag: String?, id: Int) {
        if (!isHeld(id)) super.cancel(tag, id)
    }

    /** The service no longer holds it: Android takes it away. */
    fun letGo(id: Int) = super.cancel(null, id)
}

/**
 * WorkManager's service is played by the test: it shows the notifications of jobs that ended in an earlier process.
 * Where it matters which one the service holds, it is the real one ([RealService]).
 */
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

    private fun CoroutineScope.start(id: Int, title: String, worker: CoroutineWorker = this@StaleWorkNotificationsTest.worker): Job = launch(Dispatchers.Default) {
        val notification = WorkNotification(app, id)
        launch { notification.keepRight(worker) }
        notification.promote(worker, title)
    }

    /** The service is stopped on the main thread, which is the test's own. */
    private suspend fun waitUntil(ms: Long, isTrue: () -> Boolean) = withTimeout(ms) {
        while (!isTrue()) {
            realService?.takeStarts()
            shadowOf(Looper.getMainLooper()).idle()
            delay(20)
        }
    }

    private suspend fun letPass(ms: Long) {
        repeat((ms / 20).toInt()) {
            realService?.takeStarts()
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
    fun `a full backup that starts and ends leaves the analysis its notification`() = runBlocking {
        val analysis = start(WorkNotification.LIBRARY_ID, "600 of 1200")
        waitUntil(5_000) { titleOf(WorkNotification.LIBRARY_ID) == "600 of 1200" }
        val backup = start(WorkNotification.FULL_BACKUP_ID, "37%")
        waitUntil(5_000) { titleOf(WorkNotification.FULL_BACKUP_ID) == "37%" }
        forgetStoppedServices()
        backup.cancelAndJoin()
        // WorkManager shows the one it was given again when another job ends.
        serviceShows(WorkNotification.LIBRARY_ID)
        waitUntil(5_000) { titleOf(WorkNotification.LIBRARY_ID) == "600 of 1200" && shown(WorkNotification.FULL_BACKUP_ID) == null }
        letPass(6_500)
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

    private var realService: RealService? = null

    /** WorkManager's own service and dispatcher. The test hands it the starts, as Android does. */
    private inner class RealService {
        private val service = Robolectric.buildService(SystemForegroundService::class.java).create().get()
        private val shadow = shadowOf(service)
        private var startId = 0

        val heldId get() = shadow.lastForegroundNotificationId
        val isInForeground get() = shadow.isLastForegroundNotificationAttached && !shadow.isForegroundStopped

        /** When a service takes another notification as its own, Android removes the one it had. */
        private fun <T> withSwap(action: () -> T): T {
            val before = heldId
            return action().also { if (before != 0 && before != heldId) (shadowOf(manager) as HoldingNotificationManager).letGo(before) }
        }

        fun take(intent: Intent) {
            withSwap { service.onStartCommand(intent, Service.START_FLAG_REDELIVERY, ++startId) }
        }

        fun takeStarts() {
            while (true) take(shadowOf(app).nextStartedService ?: return)
        }

        /** WorkManager tells its service that a work ended, here one that its database does not know. */
        fun endWork(id: UUID) = withSwap {
            WorkManagerImpl.getInstance(app).processor.startWork(StartStopToken(WorkGenerationalId(id.toString(), 0)))
        }
    }

    /** What WorkManager's service gets for a job that asks for the foreground. */
    private fun startsOf(id: UUID, info: ForegroundInfo): List<Intent> = WorkGenerationalId(id.toString(), 0).let {
        listOf(SystemForegroundDispatcher.createStartForegroundIntent(app, it, info), SystemForegroundDispatcher.createNotifyIntent(app, it, info))
    }

    private val realUpdater = ForegroundUpdater { _, id, info ->
        startsOf(id, info).forEach { app.startService(it) }
        Futures.immediateFuture(null)
    }

    @Test
    @Config(shadows = [HoldingNotificationManager::class])
    fun `an old notification that the service holds makes way for the running job's, and the service stays in the foreground`() = runBlocking {
        WorkManagerTestInitHelper.initializeTestWorkManager(app)
        // The earlier process: the analysis runs, meanwhile one song's chords come and go.
        val starts = mutableListOf<Intent>()
        val earlier = List(2) {
            worker { _, id, info ->
                starts += startsOf(id, info)
                Futures.immediateFuture(null)
            }
        }
        // A scope that ends: a job counts as running for as long as its coroutine.
        coroutineScope {
            WorkNotification(app, WorkNotification.LIBRARY_ID).promote(earlier[0], "599 of 1200")
            WorkNotification(app, WorkNotification.CHORDS_ID).promote(earlier[1], "1 of 1")
        }
        manager.cancelAll()
        while (shadowOf(app).nextStartedService != null) Unit

        // The next one gets all those starts again, and new work takes the place of the analysis.
        val service = RealService().also { realService = it }
        starts.forEach(service::take)
        assertEquals(WorkNotification.LIBRARY_ID, service.heldId)
        service.endWork(earlier[0].id)
        assertEquals("the fault", WorkNotification.CHORDS_ID, service.heldId)
        forgetStoppedServices()
        val analysisWorker = worker(realUpdater)
        val analysis = start(WorkNotification.LIBRARY_ID, "600 of 1200", analysisWorker)
        waitUntil(10_000) { service.heldId == WorkNotification.LIBRARY_ID && shown(WorkNotification.CHORDS_ID) == null }
        waitUntil(5_000) { titleOf(WorkNotification.LIBRARY_ID) == "600 of 1200" }
        letPass(6_500)
        assertEquals("600 of 1200", titleOf(WorkNotification.LIBRARY_ID))
        assertNull(shown(WorkNotification.CHORDS_ID))
        assertTrue(service.isInForeground)
        assertNull("the analysis needs the service", stoppedService())

        // The other way round: now the analysis ends first, and its notification is the one the service holds.
        val chords = start(WorkNotification.CHORDS_ID, "1 of 2", worker(realUpdater))
        waitUntil(5_000) { titleOf(WorkNotification.CHORDS_ID) == "1 of 2" }
        letPass(1_000)
        analysis.cancelAndJoin()
        service.endWork(analysisWorker.id)
        assertEquals(WorkNotification.LIBRARY_ID, service.heldId)
        waitUntil(10_000) { service.heldId == WorkNotification.CHORDS_ID && shown(WorkNotification.LIBRARY_ID) == null }
        waitUntil(5_000) { titleOf(WorkNotification.CHORDS_ID) == "1 of 2" }
        assertTrue(service.isInForeground)
        assertNull("the chords need the service", stoppedService())
        chords.cancelAndJoin()
        WorkManagerTestInitHelper.closeWorkDatabase()
    }

    @Test
    fun `each start of the app's process looks for them`() {
        val provider = app.packageManager.getProviderInfo(ComponentName(app, InitializationProvider::class.java), PackageManager.GET_META_DATA)
        assertNotNull(provider.metaData)
        assertTrue(provider.metaData.containsKey(StaleWorkNotificationsAtStart::class.java.name))
    }

    class IdleWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
        override suspend fun doWork() = Result.success()
    }
}
