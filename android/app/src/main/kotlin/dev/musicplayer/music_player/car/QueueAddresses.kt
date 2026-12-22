package dev.musicplayer.music_player.car

import android.content.ContentUris
import android.net.Uri
import android.provider.MediaStore
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import dev.musicplayer.music_player.playback.SongArtwork

/**
 * Gives queued songs their new MediaStore address after a rescan. Android can give a file a new id
 * (it was moved, or its storage was taken out and put back); the app finds the song again and keeps
 * its own song id, but the queue would still ask for the old address and skip the song.
 *
 * The song playing now keeps its address, because another one would start it again. It gets the new
 * one when the next song starts.
 */
class QueueAddresses(
    private val player: Player,
    private val mediaStoreIdOf: (songId: Long) -> Long?,
) : Player.Listener {
    private var isCurrentOld = false

    /** The app sent its songs again. Call it on the player's thread. */
    fun refresh() {
        val current = player.currentMediaItemIndex
        if (current == C.INDEX_UNSET || player.mediaItemCount == 0) return
        renew(current + 1, player.mediaItemCount)
        renew(0, current)
        isCurrentOld = renewed(player.getMediaItemAt(current)) != null
    }

    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
        if (isCurrentOld) refresh()
    }

    /** One Media3 call however many songs changed, as in UpcomingQueue. */
    private fun renew(from: Int, to: Int) {
        val items = (from until to).map(player::getMediaItemAt)
        val renewed = items.map(::renewed)
        val first = renewed.indexOfFirst { it != null }
        if (first < 0) return
        val last = renewed.indexOfLast { it != null }
        player.replaceMediaItems(from + first, from + last + 1, (first..last).map { renewed[it] ?: items[it] })
    }

    /** [item] with its song's address now, or null when it has it (or is not a library song). */
    private fun renewed(item: MediaItem): MediaItem? {
        val address = item.localConfiguration?.uri ?: return null
        val mediaStoreId = item.mediaId.toLongOrNull()?.let(mediaStoreIdOf) ?: return null
        val newAddress = addressOf(mediaStoreId)
        if (address == newAddress || !address.toString().startsWith("$songs/")) return null
        return item.buildUpon()
            .setUri(newAddress)
            .setMediaMetadata(item.mediaMetadata.buildUpon().setArtworkUri(artworkOf(item, address, mediaStoreId)).build())
            .build()
    }

    /** A song with hidden details has no cover address, and must not get one. */
    private fun artworkOf(item: MediaItem, oldAddress: Uri, mediaStoreId: Long): Uri? {
        val artwork = item.mediaMetadata.artworkUri
        return if (artwork == SongArtwork.uriOf(ContentUris.parseId(oldAddress))) SongArtwork.uriOf(mediaStoreId) else artwork
    }

    private companion object {
        val songs: Uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI

        fun addressOf(mediaStoreId: Long): Uri = ContentUris.withAppendedId(songs, mediaStoreId)
    }
}
