package dev.musicplayer.music_player.analysis.job

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.ServiceInfo
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import androidx.work.ForegroundInfo
import dev.musicplayer.music_player.R

/**
 * The small, silent notification Android requires while the worker runs as a foreground service
 * (so it is not stopped after 10 minutes). Type mediaProcessing on Android 15+, dataSync before
 * (its documented uses include local file processing).
 */
class AnalysisNotification(private val context: Context) {

    /**
     * Asks WorkManager to run the worker as a foreground service, showing [state]'s progress.
     * Android refuses this while the app is in the background (for example the charger was
     * plugged in later); the worker then runs as normal background work, which WorkManager stops
     * after about 10 minutes and starts again later. The worker asks again before each song, so
     * the notification shows up once the user opens the app. Returns whether it worked.
     */
    suspend fun tryPromote(worker: CoroutineWorker, state: AnalysisJobState): Boolean =
        try {
            worker.setForeground(info(state))
            true
        } catch (e: IllegalStateException) {
            lastRefusal = e.message
            false
        }

    /** Why Android last refused [tryPromote], for the log. */
    var lastRefusal: String? = null
        private set

    private fun info(state: AnalysisJobState): ForegroundInfo {
        createChannel()
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_analysis_notification)
            .setContentTitle(context.getString(R.string.analysis_notification_title))
        val progress = progressOf(state)
        if (progress != null) {
            val text = if (progress.isFillIn) R.string.analysis_notification_fill_in_of else R.string.analysis_notification_song_of
            builder
                .setContentText(context.getString(text, progress.done, progress.total))
                .setProgress(progress.total, progress.done, false)
        }
        val notification = builder
            .setOngoing(true)
            .setSilent(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROCESSING
        } else {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
        }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ForegroundInfo(NOTIFICATION_ID, notification, type)
        } else {
            ForegroundInfo(NOTIFICATION_ID, notification)
        }
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, context.getString(R.string.analysis_notification_channel), NotificationManager.IMPORTANCE_LOW),
        )
    }

    /**
     * The run the next song belongs to: [done] finished, shown as "3 of 120 songs analysed", the
     * same words and number as Home's indicator (R1-A05).
     * [isFillIn]: a fill-in run (adding tempo/key, language or loudness to songs that have tags).
     */
    data class Progress(val done: Int, val total: Int, val isFillIn: Boolean)

    companion object {
        /**
         * Full analyses use the same run counts as Home's "3 of 120 songs analysed"; fill-ins have
         * their own run. The total is never below what is done plus what still waits (a state saved
         * before the fill-in counts existed has none). Null when nothing waits.
         */
        fun progressOf(state: AnalysisJobState): Progress? {
            val next = AnalysisJobPlan.next(state) ?: return null
            return if (next in state.fillIn) {
                val done = state.fillInDoneCount
                Progress(done, maxOf(state.fillInTotalCount, done + state.fillIn.size), isFillIn = true)
            } else {
                val done = state.doneCount
                Progress(done, maxOf(state.totalCount, done + AnalysisJobPlan.fullCount(state)), isFillIn = false)
            }
        }

        private const val CHANNEL_ID = "song-analysis"

        /** Media3's playback notification uses 1001. */
        private const val NOTIFICATION_ID = 2001
    }
}
