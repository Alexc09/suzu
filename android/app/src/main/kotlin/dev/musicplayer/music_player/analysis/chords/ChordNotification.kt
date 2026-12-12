package dev.musicplayer.music_player.analysis.chords

import android.content.Context
import androidx.core.app.NotificationCompat
import androidx.work.CoroutineWorker
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.job.NotificationWords
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.extras.OpenRequests

/** What the chords' notification says, and which song a tap opens. */
data class ChordNotificationLook(val songId: Long, val title: NotificationWords, val text: NotificationWords, val percent: Int)

/**
 * What the chords' [WorkNotification] shows while chords are worked out, Fast or Detailed, built alike with the song
 * analysis (design, 2026-12-10): folded, Android shows only the title and the bar, so the title has the percent and
 * the song ("40% · <song>") and the text the words ("Analysing chords with Detailed. 2 more songs waiting."). A bar
 * with the same percent. A tap opens the song's chords if it is the song playing, otherwise the app where it was
 * (Flutter decides). [lookOf] alone decides the look.
 */
class ChordNotification(private val context: Context) {
    private val notification = WorkNotification(context, WorkNotification.CHORDS_ID)

    /** Shows [look], or updates it. Android refuses this while the app is in the background. */
    suspend fun tryPromote(worker: CoroutineWorker, look: ChordNotificationLook): Boolean =
        notification.tryPromote(worker, open = OpenRequests.chordsOf(look.songId)) { builder ->
            fill(builder, look.title.resolve(context), look.text.resolve(context), look.percent)
        }

    /** Why Android last refused [tryPromote], for the log. */
    val lastRefusal: String? get() = notification.lastRefusal

    companion object {
        const val BAR_MAX = 100

        /**
         * The song at work (otherwise the first in line) in the title, and how many other songs wait or are paused,
         * Fast or Detailed, each song once. Null when there is nothing to show.
         */
        fun lookOf(jobs: List<ChordJobStatus>): ChordNotificationLook? {
            val shown = jobs.firstOrNull { it.state == ChordJobState.RUNNING } ?: jobs.firstOrNull() ?: return null
            val othersWaiting = jobs.map { it.songId }.filter { it != shown.songId }.distinct().size
            return ChordNotificationLook(
                songId = shown.songId,
                title = NotificationWords.text(R.string.chords_notification_title, shown.percent, shown.title),
                text = textOf(shown.model, othersWaiting),
                percent = shown.percent,
            )
        }

        /**
         * Shown at once: Android 12+ otherwise holds back a foreground service's notification for about 10 seconds,
         * longer than Fast chords take, so Fast never showed.
         */
        fun fill(builder: NotificationCompat.Builder, title: String, text: String, percent: Int): NotificationCompat.Builder =
            builder
                .setContentTitle(title)
                .setContentText(text)
                .setProgress(BAR_MAX, percent, false)
                .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)

        private fun textOf(model: ChordModel, othersWaiting: Int): NotificationWords {
            val isFast = model == ChordModel.FAST
            if (othersWaiting == 0) {
                return NotificationWords.text(if (isFast) R.string.chords_notification_text_fast else R.string.chords_notification_text_detailed)
            }
            val waiting = NotificationWords.plural(R.plurals.chords_notification_waiting, othersWaiting, othersWaiting)
            val id = if (isFast) R.string.chords_notification_text_fast_waiting else R.string.chords_notification_text_detailed_waiting
            return NotificationWords.text(id, waiting)
        }
    }
}
