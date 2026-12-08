package dev.musicplayer.music_player.playback

import androidx.annotation.OptIn
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.MediaSessionService

/**
 * Lets the media notification go when the user swipes it away. Android's media card then sends the
 * session a plain stop, not the notification's "dismissed" intent, and Media3 keeps the notification
 * of a stopped player, so the card came back at once.
 *
 * Only a stop from a controller counts ([onStoppedByController]): [PlayingFileHold] stops the player
 * itself for a moment, and the notification must stay then. The next song that loads shows it again.
 */
@OptIn(UnstableApi::class)
class DismissedNotification(private val setIdleMode: (mode: Int) -> Unit) : Player.Listener {
    private var isDismissed = false

    fun onStoppedByController() {
        isDismissed = true
        setIdleMode(MediaSessionService.SHOW_NOTIFICATION_FOR_IDLE_PLAYER_NEVER)
    }

    override fun onPlaybackStateChanged(playbackState: Int) {
        if (!isDismissed || playbackState == Player.STATE_IDLE) return
        isDismissed = false
        setIdleMode(MediaSessionService.SHOW_NOTIFICATION_FOR_IDLE_PLAYER_AFTER_STOP_OR_ERROR)
    }
}
