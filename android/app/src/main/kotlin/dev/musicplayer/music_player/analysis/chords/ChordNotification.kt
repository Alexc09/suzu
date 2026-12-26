package dev.musicplayer.music_player.analysis.chords

import android.content.Context
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.job.NotificationWords
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.extras.OpenRequests
import dev.musicplayer.music_player.language.AppLanguage

/**
 * What the chords' notification says, and which song a tap opens. [lines]: one per song when several are at work,
 * shown when the notification is opened; empty for one song. [plain]: see [WorkNotification.tryPromote]; without the
 * song, because one run goes from song to song. It names the model of the start (no text goes without one).
 */
data class ChordNotificationLook(
    val songId: Long,
    val title: NotificationWords,
    val text: NotificationWords,
    val percent: Int,
    val plain: NotificationWords,
    val lines: List<NotificationWords> = emptyList(),
)

/**
 * What the chords' [WorkNotification] shows while chords are worked out, Fast or Detailed, built alike with the song
 * analysis (design, 2026-12-10): folded, Android shows only the title and the bar, so the title has the percent and
 * the song ("40% · <song>") and the text the words ("Analysing chords with Detailed. 2 more songs waiting."). A bar
 * with the same percent. A tap opens the song's chords if it is the song playing, otherwise the app where it was
 * (Flutter decides). Several songs: a line for each, shown when opened. [lookOf] alone decides the look.
 */
class ChordNotification(context: Context) {
    private val notification = WorkNotification(context, WorkNotification.CHORDS_ID)
    private val words = AppLanguage.inThisProcess(context)

    /** Shows [look], or updates it. Android refuses this while the app is in the background. */
    suspend fun tryPromote(worker: CoroutineWorker, look: ChordNotificationLook): Boolean =
        notification.tryPromote(
            worker,
            open = OpenRequests.chordsOf(look.songId),
            plain = { builder -> fillPlain(builder, look.plain.resolve(words)) },
        ) { builder ->
            fill(builder, look.title.resolve(words), look.text.resolve(words), look.percent, look.lines.map { it.resolve(words) })
        }

    /** See [WorkNotification.keepRight]. */
    suspend fun keepRight(worker: CoroutineWorker): Nothing = notification.keepRight(worker)

    /** Why Android last refused [tryPromote], for the log. */
    val lastRefusal: String? get() = notification.lastRefusal

    companion object {
        const val BAR_MAX = 100

        /** At most this many song lines; then "and 3 more waiting". */
        const val MAX_LINES = 5

        /**
         * One song left: the song at work in the title ("40% · <song>"), the model in the text. Several (design
         * §1i "The notification › Several songs"): the bar is the mean of every song of this run, a done one counting
         * 100%, the title "28% · 0 of 4 songs", and a line per song, working first, then in the order they run (a
         * Detailed song that a Fast song paused says "Waiting"). Null when there is nothing to show.
         */
        fun lookOf(run: ChordRun): ChordNotificationLook? {
            val jobs = run.jobs
            val shown = jobs.firstOrNull { it.state == ChordJobState.RUNNING } ?: jobs.firstOrNull() ?: return null
            if (jobs.size == 1) {
                return ChordNotificationLook(
                    songId = shown.songId,
                    title = NotificationWords.text(R.string.chords_notification_title, shown.percent, shown.title),
                    text = textOf(shown.model),
                    percent = shown.percent,
                    plain = textOf(shown.model),
                )
            }
            val total = run.done + jobs.size
            val percent = (run.done * 100 + jobs.sumOf { it.percent }) / total
            val songLines = jobs.map(::lineOf)
            val lines = if (songLines.size <= MAX_LINES) songLines else {
                val more = songLines.size - MAX_LINES
                songLines.take(MAX_LINES) + NotificationWords.plural(R.plurals.chords_notification_more_waiting, more, more)
            }
            return ChordNotificationLook(
                songId = shown.songId,
                title = NotificationWords.plural(R.plurals.chords_notification_run_title, total, percent, run.done, total),
                text = lines.first(),
                percent = percent,
                plain = textOf(shown.model),
                lines = lines,
            )
        }

        private fun lineOf(job: ChordJobStatus): NotificationWords {
            val model = NotificationWords.text(if (job.model == ChordModel.FAST) R.string.chords_model_fast else R.string.chords_model_detailed)
            return if (job.state == ChordJobState.RUNNING) {
                NotificationWords.text(R.string.chords_notification_line_working, job.percent, job.title, model)
            } else {
                NotificationWords.text(R.string.chords_notification_line_waiting, job.title, model)
            }
        }

        /**
         * Shown at once: Android 12+ otherwise holds back a foreground service's notification for about 10 seconds,
         * longer than Fast chords take, so Fast never showed.
         */
        fun fill(builder: NotificationCompat.Builder, title: String, text: String, percent: Int, lines: List<String> = emptyList()): NotificationCompat.Builder =
            builder
                .setContentTitle(title)
                .setContentText(text)
                .setProgress(BAR_MAX, percent, false)
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
                // Big text, not InboxStyle: Android's big-text layout keeps the bar under the text (design: check this).
                .setStyle(if (lines.isEmpty()) null else NotificationCompat.BigTextStyle().bigText(lines.joinToString("\n")))

        /** The look for WorkManager ([WorkNotification.tryPromote]): one sentence and a bar that only moves. Shown at once like [fill]. */
        fun fillPlain(builder: NotificationCompat.Builder, title: String): NotificationCompat.Builder =
            builder
                .setContentTitle(title)
                .setProgress(0, 0, true)
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)

        /** "Analysing chords with Fast." */
        fun textOf(model: ChordModel) =
            NotificationWords.text(if (model == ChordModel.FAST) R.string.chords_notification_text_fast else R.string.chords_notification_text_detailed)
    }
}
