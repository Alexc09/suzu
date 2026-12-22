package dev.musicplayer.music_player.bridge

import android.os.Bundle
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.Player
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.SongArtwork
import dev.musicplayer.music_player.playback.showsPause

/** Converts between the bridge's queue and player types and Media3's types. */
object QueueItemMapping {
    private const val EXTRA_MEDIA_STORE_ID = "mediaStoreId"
    private const val EXTRA_DURATION_MS = "durationMs"
    private const val NO_INDEX = -1L
    private const val NANOS_PER_MICRO = 1_000L

    /**
     * Carries no URI: the session plays only songs in [KnownSongs] and builds the URI itself
     * (see PlaybackSessionCallback). Call [KnownSongs.remember] for the item first.
     * [unknownArtist] is shown for a song with no artist, as the app shows it (null: no line).
     */
    fun toMediaItem(item: QueueItem, unknownArtist: String? = null): MediaItem {
        val extras = Bundle().apply {
            putLong(EXTRA_MEDIA_STORE_ID, item.mediaStoreId)
            putLong(EXTRA_DURATION_MS, item.durationMs)
        }
        return MediaItem.Builder()
            .setMediaId(item.songId.toString())
            .setMediaMetadata(
                MediaMetadata.Builder()
                    .setTitle(item.title)
                    // Never "": the notification would show an empty artist line.
                    .setArtist(item.artist.ifBlank { unknownArtist })
                    .setAlbumTitle(item.album.ifBlank { null })
                    .setArtworkUri(SongArtwork.uriOf(item.mediaStoreId))
                    .setIsPlayable(true)
                    .setIsBrowsable(false)
                    .setExtras(extras)
                    .build(),
            )
            .build()
    }

    /**
     * The song id in the item's media id, or null when it is not one. The session admits only
     * known songs, but a bad item must never crash the player's listeners, so callers skip it.
     */
    fun songIdOf(item: MediaItem): Long? = item.mediaId.toLongOrNull()

    /**
     * isPlaying is what Play/Pause shows ([showsPause]), not whether sound comes out this very moment.
     * Items that are not songs are left out, and currentIndex counts only the songs. The position
     * carries the moment it was read (System.nanoTime, the clock of Dart's Timeline.now), so
     * Flutter can allow for the time the state takes to arrive.
     */
    fun toPlayerState(player: Player): PlayerState {
        val currentItem = player.currentMediaItem
        val songIdsByIndex = (0 until player.mediaItemCount).map { songIdOf(player.getMediaItemAt(it)) }
        val currentSongId = currentItem?.let(::songIdOf)
        val currentIndex = if (currentSongId == null) {
            NO_INDEX
        } else {
            songIdsByIndex.take(player.currentMediaItemIndex).count { it != null }.toLong()
        }
        return PlayerState(
            isPlaying = player.showsPause,
            currentIndex = currentIndex,
            currentSongId = currentSongId,
            positionAtUs = System.nanoTime() / NANOS_PER_MICRO,
            positionMs = player.currentPosition,
            durationMs = durationMsOf(player, currentItem),
            bufferedMs = player.bufferedPosition,
            repeatMode = toBridgeRepeatMode(player.repeatMode),
            queueSongIds = songIdsByIndex.filterNotNull(),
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
