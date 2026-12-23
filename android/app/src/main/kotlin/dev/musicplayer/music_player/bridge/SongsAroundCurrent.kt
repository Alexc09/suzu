package dev.musicplayer.music_player.bridge

import androidx.media3.common.MediaItem
import androidx.media3.common.Player

/**
 * Replaces the songs before and after the current one, which plays on (shuffle on and off). Media3
 * has no single command for both sides: a range that holds the current item loads it anew. So this
 * is two commands in one turn of the main thread, however long the queue is. The MediaController
 * reports them as one change, and takes the session's state again only after both.
 */
object SongsAroundCurrent {
    /** The songs between the current one, at [currentIndex], and [fromIndex] stay too. */
    fun replace(player: Player, currentIndex: Long, before: List<MediaItem>, fromIndex: Long, upcoming: List<MediaItem>) {
        val itemCount = player.mediaItemCount
        val current = player.currentMediaItemIndex
        require(itemCount > 0 && currentIndex == current.toLong()) {
            "The current song is at $current of $itemCount songs, not at $currentIndex"
        }
        require(fromIndex in current + 1L..itemCount) {
            "fromIndex $fromIndex must be from ${current + 1} to $itemCount (after the current song)"
        }
        // The later songs first: the earlier ones move the places after them.
        replaceRange(player, fromIndex.toInt(), itemCount, upcoming)
        replaceRange(player, 0, current, before)
    }

    private fun replaceRange(player: Player, from: Int, to: Int, items: List<MediaItem>) {
        if (from < to || items.isNotEmpty()) player.replaceMediaItems(from, to, items)
    }
}
