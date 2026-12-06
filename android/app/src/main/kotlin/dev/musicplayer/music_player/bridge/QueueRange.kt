package dev.musicplayer.music_player.bridge

import androidx.media3.common.MediaItem
import androidx.media3.common.Player

/**
 * Replaces a range of the queue that does not hold the current song with one Media3 call, so the
 * current song keeps playing (Delete from phone drops deleted songs before it; Undo puts them
 * back). One command, never a loop of removes: see [UpcomingQueue].
 */
object QueueRange {
    fun replace(player: Player, fromIndex: Long, toIndex: Long, items: List<MediaItem>) {
        val itemCount = player.mediaItemCount
        require(fromIndex in 0..toIndex && toIndex <= itemCount) {
            "Range $fromIndex..$toIndex is outside the queue of $itemCount songs"
        }
        val current = player.currentMediaItemIndex
        require(itemCount == 0 || current !in fromIndex until toIndex) {
            "Range $fromIndex..$toIndex holds the current song ($current)"
        }
        player.replaceMediaItems(fromIndex.toInt(), toIndex.toInt(), items)
    }
}
