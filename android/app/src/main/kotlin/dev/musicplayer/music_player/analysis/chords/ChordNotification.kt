package dev.musicplayer.music_player.analysis.chords

import android.content.Context
import androidx.work.CoroutineWorker
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.job.NotificationWords
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.extras.OpenRequests

/**
 * What the chords' [WorkNotification] shows while chords are worked out, Fast or Detailed, built alike with the song
 * analysis (design, 2026-12-10): folded, Android shows only the title and the bar, so the title has the percent and
 * the song ("40% · <song>") and the text the words ("Analysing chords with Detailed. 2 more songs waiting."). A bar
 * with the same percent. A tap opens the song's chords if it is the song playing, otherwise the app where it was
 * (Flutter decides).
 */
class ChordNotification(private val context: Context) {
    private val notification = WorkNotification(context, WorkNotification.CHORDS_ID)

    /** Shows [status], or updates it. Android refuses this while the app is in the background. */
    suspend fun tryPromote(worker: CoroutineWorker, status: ChordStatus): Boolean =
        notification.tryPromote(worker, open = OpenRequests.chordsOf(status.songId)) { builder ->
            builder
                .setContentTitle(titleOf(status).resolve(context))
                .setContentText(textOf(status).resolve(context))
                .setProgress(BAR_MAX, status.percent, false)
        }

    /** Why Android last refused [tryPromote], for the log. */
    val lastRefusal: String? get() = notification.lastRefusal

    companion object {
        const val BAR_MAX = 100

        fun titleOf(status: ChordStatus) = NotificationWords.text(R.string.chords_notification_title, status.percent, status.title)

        fun textOf(status: ChordStatus): NotificationWords {
            val isFast = status.model == ChordModel.FAST
            if (status.othersWaiting == 0) {
                return NotificationWords.text(if (isFast) R.string.chords_notification_text_fast else R.string.chords_notification_text_detailed)
            }
            val waiting = NotificationWords.plural(R.plurals.chords_notification_waiting, status.othersWaiting, status.othersWaiting)
            val id = if (isFast) R.string.chords_notification_text_fast_waiting else R.string.chords_notification_text_detailed_waiting
            return NotificationWords.text(id, waiting)
        }
    }
}
