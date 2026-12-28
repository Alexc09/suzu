package dev.musicplayer.music_player.analysis.job

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import androidx.work.ForegroundInfo
import dev.musicplayer.music_player.MainActivity
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.extras.OpenRequests
import dev.musicplayer.music_player.language.AppLanguage
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.awaitCancellation
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

/**
 * The small, silent notification Android requires while a worker runs as a foreground service
 * (so it is not stopped after 10 minutes). One for each run of a worker. [serviceType] is the kind of
 * work Android is told: one of ServiceInfo's FOREGROUND_SERVICE_TYPE numbers that the manifest gives
 * WorkManager's service.
 */
class WorkNotification(
    private val context: Context,
    private val notificationId: Int,
    private val serviceType: Int = processingServiceType(),
) {

    /**
     * Asks WorkManager to run [worker] as a foreground service; [fill] adds the words. Android
     * refuses this while the app is in the background; the worker then runs as normal background
     * work, which WorkManager stops after about 10 minutes and starts again later. Returns whether
     * it worked. A tap opens the app, and asks for [open] ([OpenRequests]) when given.
     *
     * [plain] adds words that stay true for the whole run: no count, percent or time left, and no filled bar.
     * WorkManager gets only that one, because it shows it again at any time ([keepRight]), also in the next process
     * after Android ended the app.
     */
    suspend fun tryPromote(
        worker: CoroutineWorker,
        open: String? = null,
        plain: (NotificationCompat.Builder) -> Unit,
        fill: (NotificationCompat.Builder) -> Unit,
    ): Boolean = oneAtATime.withLock { show(worker, open, plain, fill) }

    private suspend fun show(
        worker: CoroutineWorker,
        open: String?,
        plain: (NotificationCompat.Builder) -> Unit,
        fill: (NotificationCompat.Builder) -> Unit,
    ): Boolean =
        try {
            if (shown == null) {
                val given = info(worker, open, plain)
                StaleWorkNotifications.promote(given) { worker.setForeground(given) }
                // WorkManager's service may show the plain one only after the update below: [keepRight] repeats it.
                shownByWorkManager()
                StaleWorkNotifications.removeSoon(context)
            }
            update(worker, open, fill)
            shown = Shown(open, plain, fill)
            true
        } catch (e: CancellationException) {
            // An IllegalStateException too, but not Android's refusal.
            throw e
        } catch (e: IllegalStateException) {
            lastRefusal = e.message
            false
        }

    /**
     * Not with setForeground: WorkManager starts its service again for each call, and Android keeps all those starts.
     * When it ends the app, the next process gets them all at once, one notification for each: hundreds after a long
     * analysis, and Android then drops updates, the music card's too.
     */
    private fun update(worker: CoroutineWorker, open: String?, fill: (NotificationCompat.Builder) -> Unit) {
        // WorkManager has taken a stopped worker's notification away: this would bring it back for good.
        if (worker.isStopped) return
        context.getSystemService(NotificationManager::class.java).notify(notificationId, notification(open, fill))
    }

    private class Shown(
        val open: String?,
        val plain: (NotificationCompat.Builder) -> Unit,
        val fill: (NotificationCompat.Builder) -> Unit,
    )

    @Volatile
    private var shown: Shown? = null

    /** So that [showAgain] never puts older words over newer ones. */
    private val oneAtATime = Mutex()

    /**
     * Keeps the notification right while its words stay the same; runs as long as the worker. Never returns.
     * - A new language of the app: the same words in it.
     * - This job's notification came, or another job's came or went: WorkManager then shows the plain one of
     *   [tryPromote], the only one it knows ([update]). It does so a moment later, on its own threads and without a
     *   word, so this shows the newest one again a few times.
     *
     * While it runs, [StaleWorkNotifications] leaves this notification alone.
     */
    suspend fun keepRight(worker: CoroutineWorker): Nothing = coroutineScope {
        StaleWorkNotifications.noteRunning(notificationId)
        try {
            launch {
                // Also for the value at the start: the notification may have come before this listens.
                jobsChanged.collectLatest {
                    for (wait in WAITS_FOR_WORK_MANAGER_MS) {
                        delay(wait)
                        showAgain(worker)
                    }
                }
            }
            AppLanguage.inThisProcess(context).changes().collect { showAgain(worker) }
            awaitCancellation()
        } finally {
            // This job ends.
            if (shown != null) shownByWorkManager()
            StaleWorkNotifications.removeSoon(context)
        }
    }

    private suspend fun showAgain(worker: CoroutineWorker) = oneAtATime.withLock {
        shown?.let { last -> show(worker, last.open, last.plain, last.fill) }
    }

    /** Why Android last refused [tryPromote], for the log. */
    var lastRefusal: String? = null
        private set

    private fun notification(open: String?, fill: (NotificationCompat.Builder) -> Unit): Notification {
        createChannel()
        return NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .also(fill)
            .setContentIntent(openApp(open))
            .setOngoing(true)
            .setSilent(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    private fun info(worker: CoroutineWorker, open: String?, plain: (NotificationCompat.Builder) -> Unit): ForegroundInfo {
        val notification = notification(open) {
            plain(it)
            StaleWorkNotifications.markWork(it, worker.id.toString())
        }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ForegroundInfo(notificationId, notification, serviceType)
        } else {
            ForegroundInfo(notificationId, notification)
        }
    }

    /** One request code for each notification, so one's [open] does not replace the other's. */
    private fun openApp(open: String?): PendingIntent = PendingIntent.getActivity(
        context,
        notificationId,
        Intent(context, MainActivity::class.java).apply { if (open != null) putExtra(OpenRequests.EXTRA_OPEN, open) },
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, AppLanguage.inThisProcess(context).text(R.string.analysis_notification_channel), NotificationManager.IMPORTANCE_LOW),
        )
    }

    companion object {
        /** Work on sound: mediaProcessing on Android 15+, dataSync before (its documented uses include local file processing). */
        private fun processingServiceType(): Int =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROCESSING
            } else {
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            }

        /** Counts how often a job's notification came, went or was handed on, in the whole app. */
        private val jobsChanged = MutableStateFlow(0)

        /** WorkManager shows plain notifications about now: each running job shows its newest one again ([keepRight]). */
        internal fun shownByWorkManager() = jobsChanged.update { it + 1 }

        /** The waits before each repeat, one after the other. */
        internal val WAITS_FOR_WORK_MANAGER_MS = listOf(500L, 1_500L, 4_000L)

        const val CHANNEL_ID = "song-analysis"

        /**
         * Android drops an app's notification updates that come faster than about five each second, whichever
         * notification they are for: the music card's too.
         */
        const val MIN_UPDATE_MS = 1_000L

        /** Gives [show] the newest value, then again after each change, at most once in [MIN_UPDATE_MS]. Never returns. */
        suspend fun <T : Any> showEach(values: StateFlow<T?>, pause: suspend (Long) -> Unit = { delay(it) }, show: suspend (T) -> Unit): Nothing =
            values.collect { value ->
                // A StateFlow keeps only the newest value while this waits.
                if (value != null) {
                    show(value)
                    pause(MIN_UPDATE_MS)
                }
            }

        /** One number per worker, as they can run at once. Media3's playback notification uses 1001. */
        const val LIBRARY_ID = 2001
        const val CHORDS_ID = 2002
        const val LIBRARY_CHORDS_ID = 2003
        const val SONG_FILE_ID = 2004
        const val FULL_BACKUP_ID = 2005
        internal val ALL_IDS = listOf(LIBRARY_ID, CHORDS_ID, LIBRARY_CHORDS_ID, SONG_FILE_ID, FULL_BACKUP_ID)
    }
}
