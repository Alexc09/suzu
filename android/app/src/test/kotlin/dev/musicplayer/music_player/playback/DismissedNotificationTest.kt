package dev.musicplayer.music_player.playback

import androidx.media3.common.Player
import androidx.media3.session.MediaSessionService.SHOW_NOTIFICATION_FOR_IDLE_PLAYER_AFTER_STOP_OR_ERROR
import androidx.media3.session.MediaSessionService.SHOW_NOTIFICATION_FOR_IDLE_PLAYER_NEVER
import org.junit.Assert.assertEquals
import org.junit.Test

class DismissedNotificationTest {
    private val modes = mutableListOf<Int>()
    private val dismissed = DismissedNotification(modes::add)

    @Test
    fun aStopFromTheMediaCardHidesTheNotificationUntilASongLoadsAgain() {
        dismissed.onStoppedByController()
        dismissed.onPlaybackStateChanged(Player.STATE_IDLE)
        assertEquals(listOf(SHOW_NOTIFICATION_FOR_IDLE_PLAYER_NEVER), modes)

        dismissed.onPlaybackStateChanged(Player.STATE_BUFFERING)
        dismissed.onPlaybackStateChanged(Player.STATE_READY)
        assertEquals(
            listOf(SHOW_NOTIFICATION_FOR_IDLE_PLAYER_NEVER, SHOW_NOTIFICATION_FOR_IDLE_PLAYER_AFTER_STOP_OR_ERROR),
            modes,
        )
    }

    @Test
    fun theAppsOwnStopWhileAFileIsWrittenKeepsTheNotification() {
        dismissed.onPlaybackStateChanged(Player.STATE_IDLE)
        dismissed.onPlaybackStateChanged(Player.STATE_BUFFERING)
        assertEquals(emptyList<Int>(), modes)
    }
}
