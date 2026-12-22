package dev.musicplayer.music_player.bridge

import androidx.media3.common.MediaItem
import androidx.media3.common.Player

/**
 * Gives songs in the queue their new title, artist and album after a tag edit, so the notification,
 * lock screen, widgets and car show them. One Media3 call for the whole range, however many songs
 * (see [UpcomingQueue]); the files are the same ones, so Media3 changes the items in place and the
 * current song plays on (also from an old address: `QueueAddresses.replaceSongs`).
 */
object QueueFacts {
    fun update(player: Player, items: List<MediaItem>) {
        val newById = items.associateBy { it.mediaId }
        val queue = (0 until player.mediaItemCount).map(player::getMediaItemAt)
        val from = queue.indexOfFirst { it.mediaId in newById }
        if (from < 0) return
        val to = queue.indexOfLast { it.mediaId in newById } + 1
        player.replaceMediaItems(from, to, queue.subList(from, to).map { newById[it.mediaId] ?: it })
    }
}
