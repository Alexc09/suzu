package dev.musicplayer.music_player.analysis.job

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.ServiceInfo
import android.os.Build
import android.util.Log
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
     * Asks WorkManager to run the worker as a foreground service. Android refuses this when the
     * app is in the background (for example the charger was plugged in later); the worker then
     * runs as normal background work, which WorkManager stops after about 10 minutes and starts
     * again later. Returns whether it worked.
     */
    suspend fun tryPromote(worker: CoroutineWorker, state: AnalysisJobState): Boolean =
        try {
            worker.setForeground(info(state))
            true
        } catch (e: IllegalStateException) {
            Log.i(TAG, "Runs without a foreground service: ${e.message}")
            false
        }

    suspend fun update(worker: CoroutineWorker, state: AnalysisJobState) {
        try {
            worker.setForeground(info(state))
        } catch (e: IllegalStateException) {
            // The progress text is a nicety; the work goes on without the new text.
            Log.i(TAG, "Could not update the notification: ${e.message}")
        }
    }

    private fun info(state: AnalysisJobState): ForegroundInfo {
        createChannel()
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_analysis_notification)
            .setContentTitle(context.getString(R.string.analysis_notification_title))
        val progress = progressOf(state)
        if (progress != null) {
            val text = if (progress.isFillIn) R.string.analysis_notification_fill_in_of else R.string.analysis_notification_song_of
            builder
                .setContentText(context.getString(text, progress.song, progress.total))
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
     * The run the next song belongs to: [done] finished, [song] is the one being worked on now.
     * [isFillIn]: a fill-in run (adding tempo/key, language or loudness to songs that have tags).
     */
    data class Progress(val done: Int, val total: Int, val isFillIn: Boolean) {
        val song get() = done + 1
    }

    companion object {
        /**
         * Full analyses use the same run counts as Home's "Analysing 3 of 120 songs"; fill-ins have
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

        private const val TAG = "AnalysisNotification"
        private const val CHANNEL_ID = "song-analysis"

        /** Media3's playback notification uses 1001. */
        private const val NOTIFICATION_ID = 2001
    }
}
