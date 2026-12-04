package dev.musicplayer.music_player.bridge

import androidx.media3.common.MediaItem
import androidx.media3.common.Player

/**
 * Replaces the songs after the current one with one Media3 call. Every queue change re-posts
 * the media notification and pushes the whole state to Flutter, so reordering ~650 songs one
 * move at a time flooded the system ("Media noti enqueue rate ... Shedding") and lagged the app.
 */
object UpcomingQueue {
    /**
     * Replaces the items from [fromIndex] to the end with [items]. [fromIndex] must be after the
     * current item (or 0 when the queue is empty), so the current song is never touched and
     * keeps playing. Through a MediaController this is one COMMAND_CHANGE_MEDIA_ITEMS request,
     * which the session passes through PlaybackSessionCallback.onAddMediaItems like any add.
     */
    fun replace(player: Player, fromIndex: Long, items: List<MediaItem>) {
        val itemCount = player.mediaItemCount
        val firstAllowedIndex = if (itemCount == 0) 0 else player.currentMediaItemIndex + 1
        require(fromIndex in firstAllowedIndex..itemCount) {
            "fromIndex $fromIndex must be from $firstAllowedIndex to $itemCount (after the current song)"
        }
        player.replaceMediaItems(fromIndex.toInt(), itemCount, items)
    }
}
