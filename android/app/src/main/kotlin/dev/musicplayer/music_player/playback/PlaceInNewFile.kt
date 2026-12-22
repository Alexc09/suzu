package dev.musicplayer.music_player.playback

import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.Timeline

/**
 * Opens the current song again after its file became another one: at the same place when the new file is
 * long enough, else from its start. The new length is known only once the file is open, and a place past
 * the end would go straight to the next song. So it opens at the start and moves on from there. Play or
 * pause, the queue and the settings stay. Runs on the player's thread.
 */
class PlaceInNewFile(private val player: Player) : Player.Listener {
    private class Place(val positionMs: Long, val oldLengthMs: Long)

    private var place: Place? = null

    fun openAgain() {
        place = Place(player.currentPosition, player.duration)
        player.seekTo(player.currentMediaItemIndex, 0)
        player.prepare()
    }

    /** Media3 tells the old file's length once more before it has opened the new one. */
    override fun onTimelineChanged(timeline: Timeline, reason: Int) {
        if (player.duration != C.TIME_UNSET && player.duration != place?.oldLengthMs) goToPlace()
    }

    /** The new file has the same length, or none that is known. */
    override fun onPlaybackStateChanged(playbackState: Int) {
        if (playbackState == Player.STATE_READY) goToPlace()
    }

    private fun goToPlace() {
        val positionMs = place?.positionMs ?: return
        place = null
        val isInSong = player.duration != C.TIME_UNSET && positionMs < player.duration
        if (isInSong && player.isCurrentMediaItemSeekable) player.seekTo(positionMs)
    }

    /** The user moved somewhere else meanwhile. */
    override fun onPositionDiscontinuity(oldPosition: Player.PositionInfo, newPosition: Player.PositionInfo, reason: Int) {
        val isOwnSeek = newPosition.positionMs == 0L
        if (reason == Player.DISCONTINUITY_REASON_SEEK && !isOwnSeek) place = null
    }

    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
        place = null
    }
}
