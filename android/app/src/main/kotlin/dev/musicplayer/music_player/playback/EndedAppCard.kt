package dev.musicplayer.music_player.playback

import android.app.Notification
import android.app.PendingIntent
import android.content.Context
import android.graphics.drawable.Icon
import androidx.media3.session.R

/**
 * The media notification that the app left behind when Android ended it while music played. Its
 * session is gone, so Android's media card takes the buttons from the notification itself, and that
 * still offers Pause. Android even posts it again when it restarts the service.
 */
object EndedAppCard {
    /** Puts Play in place of Pause. False when there is no Pause: then [card] is right as it is. */
    fun offerPlay(context: Context, card: Notification, play: PendingIntent): Boolean {
        val actions = card.actions ?: return false
        @Suppress("DEPRECATION") // Icon.getResId came with Android 9.
        val pauseIndex = actions.indexOfFirst { it.icon == R.drawable.media3_icon_pause }
        if (pauseIndex < 0) return false
        card.actions = actions.copyOf().also {
            it[pauseIndex] = Notification.Action.Builder(
                Icon.createWithResource(context, R.drawable.media3_icon_play),
                context.getString(R.string.media3_controls_play_description),
                play,
            ).addExtras(actions[pauseIndex].extras).build()
        }
        return true
    }
}
