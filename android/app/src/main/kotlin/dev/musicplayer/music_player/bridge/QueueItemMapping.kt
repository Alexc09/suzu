package dev.musicplayer.music_player.bridge

import android.net.Uri
import android.os.Bundle
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player

/** Converts between the bridge's queue and player types and Media3's types. */
object QueueItemMapping {
    private const val EXTRA_MEDIA_STORE_ID = "mediaStoreId"
    private const val EXTRA_DURATION_MS = "durationMs"
    private const val NO_INDEX = -1L

    fun toMediaItem(item: QueueItem): MediaItem {
        val uri = Uri.parse(item.uri)
        val extras = Bundle().apply {
            putLong(EXTRA_MEDIA_STORE_ID, item.mediaStoreId)
            putLong(EXTRA_DURATION_MS, item.durationMs)
        }
        return MediaItem.Builder()
            .setMediaId(item.songId.toString())
            .setUri(uri)
            // The URI must also travel here: see PlaybackSessionCallback.onAddMediaItems.
            .setRequestMetadata(MediaItem.RequestMetadata.Builder().setMediaUri(uri).build())
            .setMediaMetadata(
                MediaMetadata.Builder()
                    .setTitle(item.title)
                    .setArtist(item.artist)
                    .setAlbumTitle(item.album)
                    .setIsPlayable(true)
                    .setIsBrowsable(false)
                    .setExtras(extras)
                    .build(),
            )
            .build()
    }

    fun songIdOf(item: MediaItem): Long =
        item.mediaId.toLongOrNull()
            ?: error("Queue item has media id \"${item.mediaId}\"; expected a song id")

    fun toPlayerState(player: Player): PlayerState {
        val currentItem = player.currentMediaItem
        val queueSongIds = (0 until player.mediaItemCount).map { songIdOf(player.getMediaItemAt(it)) }
        return PlayerState(
            isPlaying = player.isPlaying,
            currentIndex = if (currentItem == null) NO_INDEX else player.currentMediaItemIndex.toLong(),
            currentSongId = currentItem?.let(::songIdOf),
            positionMs = player.currentPosition,
            durationMs = durationMsOf(player, currentItem),
            bufferedMs = player.bufferedPosition,
            repeatMode = toBridgeRepeatMode(player.repeatMode),
            queueSongIds = queueSongIds,
            errorMessage = player.playerError?.let { "${it.errorCodeName}: ${it.message}" },
        )
    }

    fun toMedia3RepeatMode(mode: RepeatMode): Int = when (mode) {
        RepeatMode.OFF -> Player.REPEAT_MODE_OFF
        RepeatMode.ALL -> Player.REPEAT_MODE_ALL
        RepeatMode.ONE -> Player.REPEAT_MODE_ONE
    }

    private fun toBridgeRepeatMode(mode: Int): RepeatMode = when (mode) {
        Player.REPEAT_MODE_OFF -> RepeatMode.OFF
        Player.REPEAT_MODE_ALL -> RepeatMode.ALL
        Player.REPEAT_MODE_ONE -> RepeatMode.ONE
        else -> error("Unknown Media3 repeat mode $mode")
    }

    /** The player knows the duration only once the file is loaded; until then use MediaStore's. */
    private fun durationMsOf(player: Player, currentItem: MediaItem?): Long {
        val playerDurationMs = player.duration
        if (playerDurationMs != C.TIME_UNSET) return playerDurationMs
        return currentItem?.mediaMetadata?.extras?.getLong(EXTRA_DURATION_MS) ?: 0L
    }
}
