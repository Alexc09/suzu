package dev.musicplayer.music_player.fullbackup

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import androidx.annotation.StringRes
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.job.NotificationWords
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.language.AppLanguage
import kotlin.concurrent.thread
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.StateFlow

/** What the notification says. [plain]: the title without the percent, see [WorkNotification.tryPromote]. */
data class FullBackupNotificationLook(val title: NotificationWords, val percent: Int, val plain: NotificationWords)

/**
 * The [WorkNotification] while a full backup is made or its songs are put back: the percent, a bar, and Stop. A tap opens the app where it was.
 * [lookOf] alone decides the look. It goes when the work ends.
 */
class FullBackupNotification(private val context: Context) {
    private val notification = WorkNotification(context, WorkNotification.FULL_BACKUP_ID, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
    private val words = AppLanguage.inThisProcess(context)

    /** Shows [look], or updates it. Android refuses this while the app is in the background. */
    suspend fun tryPromote(worker: CoroutineWorker, look: FullBackupNotificationLook): Boolean =
        notification.tryPromote(
            worker,
            plain = { builder -> fill(builder, look.plain, percent = null) },
        ) { builder -> fill(builder, look.title, look.percent) }

    private fun fill(builder: NotificationCompat.Builder, title: NotificationWords, percent: Int?) {
        fill(builder, title.resolve(words), percent, words.text(R.string.full_backup_notification_stop), stopIntent(context))
    }

    /** See [WorkNotification.keepRight]. */
    suspend fun keepRight(worker: CoroutineWorker): Nothing = notification.keepRight(worker)

    /** Why Android last refused [tryPromote], for the log. */
    val lastRefusal: String? get() = notification.lastRefusal

    companion object {
        private const val BAR_MAX = 100

        /** Null when no job is at work. */
        fun lookOf(state: JobState?): FullBackupNotificationLook? = when (state) {
            is FullBackupState.Running ->
                lookOf(state, R.string.full_backup_notification_title, R.string.full_backup_notification_title_no_percent)
            is SongRestoreState.Running ->
                lookOf(state, R.string.song_restore_notification_title, R.string.song_restore_notification_title_no_percent)
            else -> null
        }

        private fun lookOf(state: RunningJobState, @StringRes title: Int, @StringRes plain: Int) =
            FullBackupNotificationLook(NotificationWords.text(title, state.percent), state.percent, NotificationWords.text(plain))

        /** Gives [show] the newest look, then again after each change, at most once in [WorkNotification.MIN_UPDATE_MS]. Never returns. */
        suspend fun showEach(
            states: StateFlow<JobState?>,
            pause: suspend (Long) -> Unit = { delay(it) },
            show: suspend (FullBackupNotificationLook) -> Unit,
        ): Nothing = states.collect { state ->
            // A StateFlow keeps only the newest state while this waits.
            lookOf(state)?.let { look ->
                show(look)
                pause(WorkNotification.MIN_UPDATE_MS)
            }
        }

        /** Shown at once: Android 12+ otherwise holds back a foreground service's notification for about 10 seconds. */
        fun fill(builder: NotificationCompat.Builder, title: String, percent: Int?, stopText: String, stop: PendingIntent): NotificationCompat.Builder =
            builder
                .setContentTitle(title)
                .setProgress(BAR_MAX, percent ?: 0, percent == null)
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
                // No icon: Android shows only the words of an action since Android 7.
                .addAction(0, stopText, stop)

        /** The app's own receiver, not WorkManager's cancel intent: that would look as if Android had cut the backup off. */
        fun stopIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
            context,
            WorkNotification.FULL_BACKUP_ID,
            Intent(context, FullBackupStopReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE,
        )
    }
}

/** Stop in the notification. */
class FullBackupStopReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Not on the main thread, as it can wait for the disk.
        thread(name = "full-backup-stop") { FullBackupWork.stop() }
    }
}
