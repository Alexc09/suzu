package dev.musicplayer.music_player.analysis.job

import android.content.Context
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.language.AppLanguage

/** What the library analysis' [WorkNotification] shows. */
class AnalysisNotification(context: Context) {
    private val notification = WorkNotification(context, WorkNotification.LIBRARY_ID)
    private val words = AppLanguage.inThisProcess(context)

    /**
     * Asks WorkManager to run the worker as a foreground service, showing [state]'s progress
     * and the time left for [musicLeftMs] of music.
     * Android refuses this while the app is in the background (for example the charger was
     * plugged in later). The worker asks again before each song, so the notification shows up once
     * the user opens the app. Returns whether it worked.
     */
    suspend fun tryPromote(worker: CoroutineWorker, state: AnalysisJobState, musicLeftMs: () -> Long?): Boolean {
        val content = contentOf(state, musicLeftMs)
        return notification.tryPromote(worker, plain = ::fillPlain) { builder -> fill(builder, content) }
    }

    /** See [WorkNotification.keepRight]. */
    suspend fun keepRight(worker: CoroutineWorker): Nothing = notification.keepRight(worker)

    /** Why Android last refused [tryPromote], for the log. */
    val lastRefusal: String? get() = notification.lastRefusal

    /** True for the whole run, fill-ins too. */
    private fun fillPlain(builder: NotificationCompat.Builder) {
        builder.setContentTitle(words.text(R.string.analysis_notification_title)).setProgress(0, 0, true)
    }

    private fun fill(builder: NotificationCompat.Builder, content: Content) {
        builder.setContentTitle(content.title.resolve(words))
        if (content.text != null) {
            val text = content.text.resolve(words)
            // Opened, Android then shows the whole text, also with large text.
            builder.setContentText(text).setProgress(content.barMax, content.barDone, false)
                .setStyle(NotificationCompat.BigTextStyle().bigText(text))
        }
    }

    /**
     * What the notification shows: [done] of [total], the songs of this run.
     * [isFillIn]: a fill-in run (adding tempo/key, language, loudness or the length to songs that have tags).
     */
    data class Progress(val done: Int, val total: Int, val isFillIn: Boolean) {
        val percent get() = NotificationWords.percentOf(done, total)
    }

    /** The notification's words and bar. [text] null: nothing to count, so no text and no bar. */
    data class Content(
        val title: NotificationWords,
        val text: NotificationWords? = null,
        val barDone: Int = 0,
        val barMax: Int = 0,
    )

    companion object {
        /**
         * Folded, Android shows only the title and the bar, so every number is in the title, time first, then the
         * percent and the count: "2 min left · 20% · 1 of 5 songs". Large text cuts the end, which the percent and
         * the bar already say. The words are in the text. The time always uses the speed in the background: that is
         * where the notification is read. Fill-ins show no time.
         */
        fun contentOf(state: AnalysisJobState, musicLeftMs: () -> Long?): Content {
            val progress = progressOf(state) ?: return Content(NotificationWords.text(R.string.analysis_notification_title))
            val count = NotificationWords.text(
                R.string.analysis_notification_percent_count,
                progress.percent,
                NotificationWords.plural(R.plurals.analysis_notification_songs, progress.total, progress.done, progress.total),
            )
            val minutes = if (progress.isFillIn) null else AnalysisTimeLeft.minutesInBackground(state, musicLeftMs)
            val title = if (minutes == null) count else NotificationWords.text(R.string.analysis_notification_time_and, timeLeft(minutes), count)
            val text = when {
                progress.isFillIn -> R.string.analysis_notification_fill_in
                minutes == null -> R.string.analysis_notification_working_out
                else -> R.string.analysis_notification_running
            }
            return Content(title, NotificationWords.text(text), barDone = progress.done, barMax = progress.total)
        }

        private fun timeLeft(roundedMinutes: Int): NotificationWords {
            val hours = roundedMinutes / AnalysisTimeLeft.MINUTES_PER_HOUR
            val minutes = roundedMinutes % AnalysisTimeLeft.MINUTES_PER_HOUR
            return when {
                roundedMinutes == 0 -> NotificationWords.text(R.string.analysis_notification_left_under_a_minute)
                hours == 0 -> NotificationWords.text(R.string.analysis_notification_left_minutes, minutes)
                minutes == 0 -> NotificationWords.text(R.string.analysis_notification_left_hours, hours)
                else -> NotificationWords.text(R.string.analysis_notification_left_hours_minutes, hours, minutes)
            }
        }

        /**
         * The songs of this run (design, 2026-12-10): after a rescan that found 5 new songs, "1 of 5", not the
         * library's "213 of 651". Fill-ins have their own run ("1 of 3"). A total is never below what is done plus
         * what still waits (a state saved before the fill-in counts existed has none). Null when nothing waits.
         */
        fun progressOf(state: AnalysisJobState): Progress? {
            val next = AnalysisJobPlan.next(state) ?: return null
            if (next in state.fillIn) {
                val done = state.fillInDoneCount
                return Progress(done, maxOf(state.fillInTotalCount, done + state.fillIn.size), isFillIn = true)
            }
            val done = state.doneCount
            return Progress(done, maxOf(state.totalCount, done + AnalysisJobPlan.fullCount(state)), isFillIn = false)
        }
    }
}
