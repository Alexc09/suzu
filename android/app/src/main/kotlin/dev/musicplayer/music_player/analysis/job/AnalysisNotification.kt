package dev.musicplayer.music_player.analysis.job

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import androidx.annotation.StringRes
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import androidx.work.ForegroundInfo
import dev.musicplayer.music_player.MainActivity
import dev.musicplayer.music_player.R

/**
 * The small, silent notification Android requires while the worker runs as a foreground service
 * (so it is not stopped after 10 minutes). Type mediaProcessing on Android 15+, dataSync before
 * (its documented uses include local file processing).
 */
class AnalysisNotification(private val context: Context) {

    /**
     * Asks WorkManager to run the worker as a foreground service, showing [state]'s progress
     * and the time left for [musicLeftMs] of music.
     * Android refuses this while the app is in the background (for example the charger was
     * plugged in later); the worker then runs as normal background work, which WorkManager stops
     * after about 10 minutes and starts again later. The worker asks again before each song, so
     * the notification shows up once the user opens the app. Returns whether it worked.
     */
    suspend fun tryPromote(worker: CoroutineWorker, state: AnalysisJobState, musicLeftMs: () -> Long?): Boolean =
        try {
            worker.setForeground(info(state, musicLeftMs))
            true
        } catch (e: IllegalStateException) {
            lastRefusal = e.message
            false
        }

    /** Why Android last refused [tryPromote], for the log. */
    var lastRefusal: String? = null
        private set

    private fun info(state: AnalysisJobState, musicLeftMs: () -> Long?): ForegroundInfo {
        createChannel()
        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_analysis_notification)
        val content = contentOf(state, musicLeftMs)
        builder.setContentTitle(textOf(content.title))
        if (content.text != null) {
            val text = textOf(content.text)
            builder.setContentText(text).setProgress(content.barMax, content.barDone, content.isBarMoving)
            // Two sentences: opened, Android then shows all of them, also with large text.
            if (content.isLongText) builder.setStyle(NotificationCompat.BigTextStyle().bigText(text))
        }
        val notification = builder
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
            ForegroundInfo(NOTIFICATION_ID, notification, type)
        } else {
            ForegroundInfo(NOTIFICATION_ID, notification)
        }
    }

    private fun textOf(words: Words): String = context.getString(words.id, *words.numbers.toTypedArray())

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

    /**
     * What the notification shows: [done] of [total], with the same words as Home.
     * [isFillIn]: a fill-in run (adding tempo/key, language or loudness to songs that have tags).
     */
    data class Progress(val done: Int, val total: Int, val isFillIn: Boolean)

    /** A text from strings.xml with its numbers filled in. */
    data class Words(@param:StringRes val id: Int, val numbers: List<Int> = emptyList()) {
        constructor(@StringRes id: Int, vararg numbers: Int) : this(id, numbers.toList())
    }

    /** The notification's words and bar. [text] null: nothing to count, so no text and no bar. */
    data class Content(
        val title: Words,
        val text: Words? = null,
        val isLongText: Boolean = false,
        val barDone: Int = 0,
        val barMax: Int = 0,
        /** A bar that only moves, with no amount. */
        val isBarMoving: Boolean = false,
    )

    companion object {
        /**
         * While full analyses run, the time left is in the title, because Android shows only the title
         * and the bar when the notification is folded. It always uses the speed in the background:
         * that is where the notification is read. Fill-ins show no time.
         */
        fun contentOf(state: AnalysisJobState, musicLeftMs: () -> Long?): Content {
            val plainTitle = Words(R.string.analysis_notification_title)
            val progress = progressOf(state) ?: return Content(plainTitle)
            if (progress.isFillIn) {
                val text = Words(R.string.analysis_notification_fill_in_of, progress.done, progress.total)
                return Content(plainTitle, text, barDone = progress.done, barMax = progress.total)
            }
            val minutes = AnalysisTimeLeft.minutesInBackground(state, musicLeftMs)
            if (minutes == null && progress.done < AnalysisTimeLeft.SONGS_NEEDED) {
                return Content(plainTitle, Words(R.string.analysis_notification_working_out), isLongText = true, isBarMoving = true)
            }
            // No time yet after the first songs: the app stayed open, so the speed in the background is
            // not known. The songs done still show.
            return Content(
                if (minutes == null) plainTitle else timeLeftTitle(minutes),
                Words(R.string.analysis_notification_song_of, progress.done, progress.total),
                isLongText = true,
                barDone = progress.done,
                barMax = progress.total,
            )
        }

        private fun timeLeftTitle(roundedMinutes: Int): Words {
            val hours = roundedMinutes / AnalysisTimeLeft.MINUTES_PER_HOUR
            val minutes = roundedMinutes % AnalysisTimeLeft.MINUTES_PER_HOUR
            return when {
                roundedMinutes == 0 -> Words(R.string.analysis_notification_left_under_a_minute)
                hours == 0 -> Words(R.string.analysis_notification_left_minutes, minutes)
                minutes == 0 -> Words(R.string.analysis_notification_left_hours, hours)
                else -> Words(R.string.analysis_notification_left_hours_minutes, hours, minutes)
            }
        }

        /**
         * Full analyses use Home's counts (R2-F10): songs in the library not still waiting, of all
         * songs in the library, "72 of 75 songs analysed" (AnalysisJobController.progressOf in
         * Flutter). Before Flutter has sent the library count, this run's counts. Fill-ins have
         * their own run ("1 of 3 songs updated"): Home shows nothing for them, and a library count
         * would call songs that never needed an update "updated". The fill-in total is never below
         * what is done plus what still waits (a state saved before the fill-in counts existed has
         * none). Null when nothing waits.
         */
        fun progressOf(state: AnalysisJobState): Progress? {
            val next = AnalysisJobPlan.next(state) ?: return null
            if (next in state.fillIn) {
                val done = state.fillInDoneCount
                return Progress(done, maxOf(state.fillInTotalCount, done + state.fillIn.size), isFillIn = true)
            }
            val library = state.librarySongCount
            if (library > 0) {
                val remaining = state.totalCount - state.doneCount
                return Progress((library - remaining).coerceIn(0, library), library, isFillIn = false)
            }
            val done = state.doneCount
            return Progress(done, maxOf(state.totalCount, done + AnalysisJobPlan.fullCount(state)), isFillIn = false)
        }

        private const val CHANNEL_ID = "song-analysis"

        /** Media3's playback notification uses 1001. */
        private const val NOTIFICATION_ID = 2001
    }
}
