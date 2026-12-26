package dev.musicplayer.music_player.analysis.job

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.work.ForegroundInfo
import androidx.work.impl.foreground.SystemForegroundDispatcher
import androidx.work.impl.model.WorkGenerationalId
import java.util.concurrent.CopyOnWriteArrayList
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.delay
import kotlinx.coroutines.job
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/**
 * Takes away the notifications of jobs that no longer run. After Android ended the app, it gives WorkManager's service
 * in the next process every start since that service last stopped, also those of jobs that ended long ago. The service
 * shows them all, and:
 * - WorkManager takes away only the ones of jobs that end in the new process;
 * - when no job asks for the foreground there (the analysis waits for the charger, a save is not repeated), nothing
 *   stops the service, and it stays with an old notification;
 * - the service can hold an old one as its own foreground notification while another job runs. Android ignores a
 *   cancel for that one, so the service gets the running job's in its place ([handOver]).
 *
 * Shows nothing but the notification of a running job. Runs for a few seconds after a job came or went and after the
 * process started, and wakes nothing.
 */
object StaleWorkNotifications {
    /** A coroutine of a job at work, the number of its notification, and what it gave WorkManager. */
    private class Running(val id: Int, val job: Job, val given: ForegroundInfo? = null)

    /** An ended one no longer counts. */
    private val running = CopyOnWriteArrayList<Running>()

    /** Held while a job asks for the foreground: nothing is taken away in the middle of that. */
    private val promoting = Mutex()

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private var removing: Job? = null

    /** WorkManager starts its jobs again within this time after the process started. */
    val WAITS_AFTER_START_MS = listOf(4_000L, 6_000L)

    private const val TAG = "StaleWorkNotifications"

    /** In the notifications that WorkManager gets: the id of the work that gave it. */
    private const val EXTRA_WORK_ID = "dev.musicplayer.music_player.WORK_ID"

    /** WorkManager raises it only for work that is changed with updateWork, which this app does not use. */
    private const val WORK_GENERATION = 0

    private const val SERVICE = "androidx.work.impl.foreground.SystemForegroundService"

    /** The notification [id] belongs to a running job for as long as the calling coroutine is active. */
    suspend fun noteRunning(id: Int) {
        running += Running(id, currentCoroutineContext().job)
    }

    /**
     * Runs [ask], which makes the calling job a foreground service with [given]. That notification needs
     * [markWork], and only the ones that WorkManager gets may have it.
     */
    suspend fun promote(given: ForegroundInfo, ask: suspend () -> Unit) = promoting.withLock {
        running += Running(given.notificationId, currentCoroutineContext().job, given)
        ask()
    }

    /** Notes in the notification which work it is from: [handOver] reads it there, also in a later process. */
    fun markWork(builder: NotificationCompat.Builder, workId: String) {
        builder.extras.putString(EXTRA_WORK_ID, workId)
    }

    /**
     * After each of [waits]: the service shows the old ones a moment later, on its own threads, and Android ignores a
     * cancel for the one that the service holds just then. A newer call replaces an older one.
     */
    @Synchronized
    fun removeSoon(context: Context, waits: List<Long> = WorkNotification.WAITS_FOR_WORK_MANAGER_MS) {
        val app = context.applicationContext
        removing?.cancel()
        removing = scope.launch {
            waits.forEachIndexed { index, wait ->
                delay(wait)
                if (index == waits.lastIndex) stopIdleService(app)
                cancelStale(app)
            }
        }
    }

    private fun isRunning(id: Int): Boolean {
        running.removeIf { !it.job.isActive }
        return running.any { it.id == id }
    }

    private suspend fun cancelStale(app: Context) = promoting.withLock {
        val manager = app.getSystemService(NotificationManager::class.java)
        WorkNotification.ALL_IDS.filterNot(::isRunning).forEach(manager::cancel)
        handOver(app, manager)
    }

    /**
     * WorkManager's service keeps the notification of one work as its own until that work ends in this process, so one
     * that ended in an earlier process keeps it. This tells the service, in the way WorkManager does for a job's new
     * notification, that this work now has the one of a running job. The service then takes that one as its own, and
     * Android removes the old one. The service stays in the foreground all the time.
     */
    @SuppressLint("RestrictedApi") // The library's own intent, so an update that changes it does not compile.
    private fun handOver(app: Context, manager: NotificationManager) {
        val held = manager.activeNotifications.firstOrNull {
            it.id in WorkNotification.ALL_IDS && !isRunning(it.id) && it.notification.flags and Notification.FLAG_FOREGROUND_SERVICE != 0
        } ?: return
        val given = running.lastOrNull { it.job.isActive && it.given != null }?.given ?: return
        // Without the mark it has the words of a job that ran here meanwhile. Giving the service the running job's own
        // again makes it show the marked one again, for the next try of [removeSoon].
        val holder = held.notification.extras.getString(EXTRA_WORK_ID) ?: given.notification.extras.getString(EXTRA_WORK_ID) ?: return
        val notification = given.notification.clone() as Notification
        notification.extras.putString(EXTRA_WORK_ID, holder)
        val info = ForegroundInfo(given.notificationId, notification, given.foregroundServiceType)
        try {
            app.startService(SystemForegroundDispatcher.createNotifyIntent(app, WorkGenerationalId(holder, WORK_GENERATION), info))
            WorkNotification.shownByWorkManager()
        } catch (e: IllegalStateException) {
            // Android refuses it when the service has just left the foreground: then it no longer holds one either.
            Log.i(TAG, "The old notification ${held.id} is not replaced: ${e.message}")
        }
    }

    /**
     * Android ends an app that stops a service before it answered its start as a foreground service. Those answers are
     * given on the main thread, so there this comes after them; and the last start is some seconds ago ([removeSoon]).
     */
    private suspend fun stopIdleService(app: Context) = withContext(Dispatchers.Main) {
        // Not waiting here: the main thread is needed for that very start. The job's end calls removeSoon again.
        if (!promoting.tryLock()) return@withContext
        try {
            if (WorkNotification.ALL_IDS.none(::isRunning)) app.stopService(Intent().setComponent(ComponentName(app, SERVICE)))
        } finally {
            promoting.unlock()
        }
    }
}
