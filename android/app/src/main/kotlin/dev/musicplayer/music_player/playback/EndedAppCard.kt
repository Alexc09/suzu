package dev.musicplayer.music_player.playback

import android.app.Notification
import android.app.PendingIntent
import android.content.Context
import android.graphics.drawable.Icon
import androidx.media3.session.R
import dev.musicplayer.music_player.R as AppR
import dev.musicplayer.music_player.language.AppLanguage

/**
 * The media notification that the app left behind when Android ended it. Its session is gone, so
 * Android's media card takes the buttons from the notification itself. Those still offer Pause when
 * music played, and Like and Shuffle, which only the running app can carry out. Android even posts
 * the notification again when it restarts the service.
 */
object EndedAppCard {
    /** Like and Shuffle, by the icons that SessionButtons gives them. */
    private val appOnlyIcons = setOf(
        R.drawable.media3_icon_heart_filled,
        R.drawable.media3_icon_heart_unfilled,
        R.drawable.media3_icon_shuffle_off,
        R.drawable.media3_icon_shuffle_on,
        AppR.drawable.extras_ic_shuffle_similarity,
    )

    /**
     * Puts Play in place of Pause and takes Like and Shuffle away. False when [card] is right as it is.
     */
    @Suppress("DEPRECATION") // Icon.getResId came with Android 9.
    fun keepWhatWorks(context: Context, card: Notification, play: PendingIntent): Boolean {
        val actions = card.actions ?: return false
        val working = actions.filter { it.icon !in appOnlyIcons }
            .map { if (it.icon == R.drawable.media3_icon_pause) playInPlaceOf(it, context, play) else it }
        if (working == actions.asList()) return false
        card.actions = working.toTypedArray()
        return true
    }

    private fun playInPlaceOf(pause: Notification.Action, context: Context, play: PendingIntent): Notification.Action =
        Notification.Action.Builder(
            Icon.createWithResource(context, R.drawable.media3_icon_play),
            AppLanguage.inThisProcess(context).text(R.string.media3_controls_play_description),
            play,
        ).addExtras(pause.extras).build()
}
