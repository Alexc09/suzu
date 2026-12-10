package dev.musicplayer.music_player.analysis.chords

import android.content.Context
import androidx.annotation.StringRes
import androidx.work.CoroutineWorker
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.extras.OpenRequests

/**
 * What the chords' [WorkNotification] shows while chords are worked out, Fast or Detailed: "Analysing chords", the
 * song, the model, its percent and a bar with the same percent. A tap opens the song's chords if it is the song
 * playing, otherwise the app where it was (Flutter decides).
 */
class ChordNotification(private val context: Context) {
    private val notification = WorkNotification(context, WorkNotification.CHORDS_ID)

    /** Shows [status], or updates it. Android refuses this while the app is in the background. */
    suspend fun tryPromote(worker: CoroutineWorker, status: ChordStatus): Boolean =
        notification.tryPromote(worker, open = OpenRequests.chordsOf(status.songId)) { builder ->
            val text = textOf(status)
            builder
                .setContentTitle(context.getString(R.string.chords_notification_title))
                .setContentText(context.getString(text.id, *text.values.toTypedArray()))
                .setProgress(BAR_MAX, status.percent, false)
        }

    /** Why Android last refused [tryPromote], for the log. */
    val lastRefusal: String? get() = notification.lastRefusal

    /** A text from strings.xml with its values filled in. */
    data class Words(@param:StringRes val id: Int, val values: List<Any>)

    companion object {
        const val BAR_MAX = 100

        /** "<song> · Fast · 40%" or "<song> · Detailed · 40%", and " · 2 more waiting" while other songs wait. */
        fun textOf(status: ChordStatus): Words {
            val isFast = status.model == ChordModel.FAST
            return if (status.othersWaiting > 0) {
                val id = if (isFast) R.string.chords_notification_text_fast_waiting else R.string.chords_notification_text_waiting
                Words(id, listOf(status.title, status.percent, status.othersWaiting))
            } else {
                Words(if (isFast) R.string.chords_notification_text_fast else R.string.chords_notification_text, listOf(status.title, status.percent))
            }
        }
    }
}
