package dev.musicplayer.music_player.songfile

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.job.NotificationWords
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.language.AppLanguage
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.StateFlow

/** What the notification says. [percent] null: the bar only moves. [plain]: the title without the percent, see [WorkNotification.tryPromote]. */
data class SongFileNotificationLook(val title: NotificationWords, val percent: Int?, val plain: NotificationWords)

/**
 * The [WorkNotification] while a song file is saved: the file's name with the percent, a bar, and Cancel. A tap opens
 * the app where it was. [lookOf] alone decides the look. Like the chords' one it goes when the work ends.
 */
class SongFileNotification(private val context: Context) {
    private val notification = WorkNotification(context, WorkNotification.SONG_FILE_ID)
    private val words = AppLanguage.inThisProcess(context)

    /** Shows [look], or updates it. Android refuses this while the app is in the background. */
    suspend fun tryPromote(worker: CoroutineWorker, look: SongFileNotificationLook): Boolean =
        notification.tryPromote(
            worker,
            plain = { builder -> fill(builder, look.plain, percent = null) },
        ) { builder -> fill(builder, look.title, look.percent) }

    private fun fill(builder: NotificationCompat.Builder, title: NotificationWords, percent: Int?) {
        fill(builder, title.resolve(words), percent, words.text(R.string.song_file_notification_cancel), cancelIntent(context))
    }

    /** See [WorkNotification.keepRight]. */
    suspend fun keepRight(worker: CoroutineWorker): Nothing = notification.keepRight(worker)

    /** Why Android last refused [tryPromote], for the log. */
    val lastRefusal: String? get() = notification.lastRefusal

    companion object {
        private const val BAR_MAX = 100

        /** Null when no save is at work. */
        fun lookOf(state: SongFileState?): SongFileNotificationLook? {
            if (state !is SongFileState.Running) return null
            // One save for each run of the worker, so the name stays true.
            val plain = NotificationWords.text(R.string.song_file_notification_title_no_percent, state.fileName)
            val title = if (state.percent == null) {
                plain
            } else {
                NotificationWords.text(R.string.song_file_notification_title, state.fileName, state.percent)
            }
            return SongFileNotificationLook(title, state.percent, plain)
        }

        /** Gives [show] the newest look, then again after each change, at most once in [WorkNotification.MIN_UPDATE_MS]. Never returns. */
        suspend fun showEach(
            states: StateFlow<SongFileState?>,
            pause: suspend (Long) -> Unit = { delay(it) },
            show: suspend (SongFileNotificationLook) -> Unit,
        ): Nothing = states.collect { state ->
            // A StateFlow keeps only the newest state while this waits.
            lookOf(state)?.let { look ->
                show(look)
                pause(WorkNotification.MIN_UPDATE_MS)
            }
        }

        /** Shown at once: Android 12+ otherwise holds back a foreground service's notification for about 10 seconds. */
        fun fill(builder: NotificationCompat.Builder, title: String, percent: Int?, cancelText: String, cancel: PendingIntent): NotificationCompat.Builder =
            builder
                .setContentTitle(title)
                .setProgress(BAR_MAX, percent ?: 0, percent == null)
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
                // No icon: Android shows only the words of an action since Android 7.
                .addAction(0, cancelText, cancel)

        /**
         * The app's own receiver, not WorkManager's cancel intent: that one would look to the worker as if Android had
         * stopped it, and the save would end as failed.
         */
        fun cancelIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
            context,
            WorkNotification.SONG_FILE_ID,
            Intent(context, SongFileCancelReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE,
        )
    }
}

/** Cancel in the notification. */
class SongFileCancelReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = SongFileWork.cancel()
}
