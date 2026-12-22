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
 * its own song id, but the queue would still ask for the old address: that song would be skipped,
 * or be another song's file by now. A song whose file changed gets its cover's new address too.
 *
 * The song that sounds now keeps its address, because another one would start it again. It gets the
 * new one when it is paused or ends, or when the next song starts. A seek and the next round of a
 * repeated song read the file again, so then it gets the new one at once.
 */
class QueueAddresses(
    private val player: Player,
    private val mediaStoreIdOf: (songId: Long) -> Long?,
) : Player.Listener {
    private var isCurrentOld = false

    /** The current song's item from the moment it got its new address until the player tells of it. */
    private var renewedCurrent: MediaItem? = null

    /** The app sent its songs again. Call it on the player's thread. */
    fun refresh() = refresh(isReadAgain = false)

    /** [isReadAgain]: the player reads the current song's file from the start or another place now. */
    private fun refresh(isReadAgain: Boolean) {
        val current = player.currentMediaItemIndex
        if (current == C.INDEX_UNSET || player.mediaItemCount == 0) return
        renew(current + 1, player.mediaItemCount)
        renew(0, current)
        renewCurrent(current, isReadAgain)
    }

    /**
     * [Player.replaceMediaItems] for a controller, whose [items] have the addresses of now. When the
     * current song is among them, with new facts (Edit tags, a scan), every song keeps its address first:
     * with a new one Media3 would put the whole range in anew, and leave the current song. [refresh]
     * then gives the new ones.
     */
    fun replaceSongs(from: Int, to: Int, items: List<MediaItem>) {
        val item = items.getOrNull(player.currentMediaItemIndex - from)
        val isSameSong = to - from == items.size && item != null && item.mediaId == player.currentMediaItem?.mediaId
        val kept = if (isSameSong) items.mapIndexed { i, new -> atOldAddress(player.getMediaItemAt(from + i), new) } else items
        player.replaceMediaItems(from, to, kept)
        if (kept.map(::addressOf) != items.map(::addressOf)) refresh()
    }

    private fun atOldAddress(old: MediaItem, new: MediaItem): MediaItem {
        val address = addressOf(old)
        val isMoved = address != null && old.mediaId == new.mediaId && address != addressOf(new)
        return if (isMoved) new.buildUpon().setUri(address).build() else new
    }

    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
        if (isCurrentOld) refresh()
    }

    override fun onPlayWhenReadyChanged(playWhenReady: Boolean, reason: Int) {
        if (isCurrentOld && !playWhenReady) refresh()
    }

    override fun onPlaybackStateChanged(playbackState: Int) {
        if (isCurrentOld && !isSounding()) refresh()
    }

    override fun onRepeatModeChanged(repeatMode: Int) {
        if (isCurrentOld) refresh()
    }

    override fun onPositionDiscontinuity(oldPosition: Player.PositionInfo, newPosition: Player.PositionInfo, reason: Int) {
        if (isCurrentOld && reason == Player.DISCONTINUITY_REASON_SEEK) refresh(isReadAgain = true)
    }

    /**
     * Whether the change to [item] is only the current song's new address, and not a song that
     * starts. True once.
     */
    fun takeRenewal(item: MediaItem?, reason: Int): Boolean {
        val renewed = renewedCurrent ?: return false
        renewedCurrent = null
        return item === renewed && reason == Player.MEDIA_ITEM_TRANSITION_REASON_PLAYLIST_CHANGED
    }

    private fun renewCurrent(index: Int, isReadAgain: Boolean) {
        isCurrentOld = false
        val item = player.getMediaItemAt(index)
        val renewed = renewed(item) ?: return
        if (addressOf(renewed) == addressOf(item)) {
            // Only the cover: Media3 changes it in place, also while the song plays.
            player.replaceMediaItem(index, renewed)
        } else if (isSounding() && !isReadAgain && !isRepeated()) {
            isCurrentOld = true
            if (renewed.mediaMetadata != item.mediaMetadata) {
                player.replaceMediaItem(index, item.buildUpon().setMediaMetadata(renewed.mediaMetadata).build())
            }
        } else {
            val positionMs = player.currentPosition
            // After the end, Play starts at the beginning by itself; a seek there would start it now.
            val isOver = player.playbackState == Player.STATE_ENDED
            renewedCurrent = renewed
            player.replaceMediaItem(index, renewed)
            if (!isOver) player.seekTo(index, positionMs)
        }
    }

    /** Playing, or about to as soon as it is loaded or a call ends. */
    private fun isSounding() = player.playWhenReady &&
        player.playbackState != Player.STATE_IDLE && player.playbackState != Player.STATE_ENDED

    /** The song itself comes next. The player opens its file for that long before this round ends. */
    private fun isRepeated() = player.repeatMode == Player.REPEAT_MODE_ONE ||
        (player.repeatMode == Player.REPEAT_MODE_ALL && player.mediaItemCount == 1)

    /** One Media3 call however many songs changed, as in UpcomingQueue. */
    private fun renew(from: Int, to: Int) {
        val items = (from until to).map(player::getMediaItemAt)
        val renewed = items.map(::renewed)
        val first = renewed.indexOfFirst { it != null }
        if (first < 0) return
        val last = renewed.indexOfLast { it != null }
        player.replaceMediaItems(from + first, from + last + 1, (first..last).map { renewed[it] ?: items[it] })
    }

    /** [item] with its file's and its cover's address now, or null when it has both (or is not a library song). */
    private fun renewed(item: MediaItem): MediaItem? {
        val address = addressOf(item) ?: return null
        if (!address.toString().startsWith("$songs/")) return null
        val mediaStoreId = item.mediaId.toLongOrNull()?.let(mediaStoreIdOf) ?: return null
        val newAddress = ContentUris.withAppendedId(songs, mediaStoreId)
        val cover = item.mediaMetadata.artworkUri
        // A song with hidden details has no cover address, and must not get one.
        val newCover = if (cover == null) null else SongArtwork.uriOf(mediaStoreId)
        if (address == newAddress && cover == newCover) return null
        return item.buildUpon()
            .setUri(newAddress)
            .setMediaMetadata(item.mediaMetadata.buildUpon().setArtworkUri(newCover).build())
            .build()
    }

    private fun addressOf(item: MediaItem): Uri? = item.localConfiguration?.uri

    private companion object {
        val songs: Uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
    }
}
