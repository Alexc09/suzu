package dev.musicplayer.music_player.analysis.job

import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import androidx.startup.Initializer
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
 *   stops the service, and it stays with an old notification.
 *
 * Only takes away, never shows anything. Runs for a few seconds after a job came or went and after the process
 * started, and wakes nothing.
 */
object StaleWorkNotifications {
    /** The coroutines of the jobs at work, with the number of their notification. An ended one no longer counts. */
    private val running = CopyOnWriteArrayList<Pair<Int, Job>>()

    /** Held while a job asks for the foreground: nothing is taken away in the middle of that. */
    private val promoting = Mutex()

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private var removing: Job? = null

    /** WorkManager starts its jobs again within this time after the process started. */
    private val WAITS_AFTER_START_MS = listOf(4_000L, 6_000L)

    private const val SERVICE = "androidx.work.impl.foreground.SystemForegroundService"

    /** The notification [id] belongs to a running job for as long as the calling coroutine is active. */
    suspend fun noteRunning(id: Int) {
        running += id to currentCoroutineContext().job
    }

    /** Runs [ask], which makes the job with notification [id] a foreground service. */
    suspend fun promote(id: Int, ask: suspend () -> Unit) = promoting.withLock {
        noteRunning(id)
        ask()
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
        running.removeIf { (_, job) -> !job.isActive }
        return running.any { it.first == id }
    }

    private suspend fun cancelStale(app: Context) = promoting.withLock {
        val manager = app.getSystemService(NotificationManager::class.java)
        WorkNotification.ALL_IDS.filterNot(::isRunning).forEach(manager::cancel)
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

    /** At the start of each process, also one that Android starts only for WorkManager's service. */
    class AtProcessStart : Initializer<Unit> {
        override fun create(context: Context) = removeSoon(context, WAITS_AFTER_START_MS)

        override fun dependencies(): List<Class<out Initializer<*>>> = emptyList()
    }
}
