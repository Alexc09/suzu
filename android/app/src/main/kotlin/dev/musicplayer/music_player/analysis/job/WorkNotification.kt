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

/**
 * The small, silent notification Android requires while a worker runs as a foreground service
 * (so it is not stopped after 10 minutes). Type mediaProcessing on Android 15+, dataSync before
 * (its documented uses include local file processing).
 */
class WorkNotification(private val context: Context, private val notificationId: Int) {

    /**
     * Asks WorkManager to run [worker] as a foreground service; [fill] adds the words. Android
     * refuses this while the app is in the background; the worker then runs as normal background
     * work, which WorkManager stops after about 10 minutes and starts again later. Returns whether
     * it worked.
     */
    suspend fun tryPromote(worker: CoroutineWorker, fill: (NotificationCompat.Builder) -> Unit): Boolean =
        try {
            worker.setForeground(info(fill))
            true
        } catch (e: IllegalStateException) {
            lastRefusal = e.message
            false
        }

    /** Why Android last refused [tryPromote], for the log. */
    var lastRefusal: String? = null
        private set

    private fun info(fill: (NotificationCompat.Builder) -> Unit): ForegroundInfo {
        createChannel()
        val notification: Notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_analysis_notification)
            .also(fill)
            .setContentIntent(openApp())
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
            ForegroundInfo(notificationId, notification, type)
        } else {
            ForegroundInfo(notificationId, notification)
        }
    }

    private fun openApp(): PendingIntent = PendingIntent.getActivity(
        context,
        0,
        Intent(context, MainActivity::class.java),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, context.getString(R.string.analysis_notification_channel), NotificationManager.IMPORTANCE_LOW),
        )
    }

    companion object {
        private const val CHANNEL_ID = "song-analysis"

        /** One number per worker, as both can run at once. Media3's playback notification uses 1001. */
        const val LIBRARY_ID = 2001
        const val CHORDS_ID = 2002
    }
}
