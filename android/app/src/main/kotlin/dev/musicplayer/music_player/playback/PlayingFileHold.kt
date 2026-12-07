package dev.musicplayer.music_player.playback

import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player

/**
 * Keeps the player off a song's file while the tag editor writes over it, and then goes on where it
 * was: the same song at the same place, playing or paused, in the same queue. `Player.stop` closes
 * the files and keeps all of that; `prepare` opens them again. Runs on the player's thread.
 *
 * The notification stays and the service stays in the foreground meanwhile (Media3 keeps both for
 * 10 minutes after a stop), so this also works with the app in the background.
 */
class PlayingFileHold(
    private val player: Player,
    private val mediaStoreIdOf: (songId: Long) -> Long?,
    private val keepAwake: KeepAwake,
) : Player.Listener {
    private var heldMediaStoreId: Long? = null
    private var isWaiting = false

    fun hold(mediaStoreId: Long) {
        heldMediaStoreId = mediaStoreId
        letGoIfReading()
    }

    /** The file is whole again (new, or put back as it was). */
    fun release() {
        heldMediaStoreId = null
        if (!isWaiting) return
        isWaiting = false
        if (player.playbackState == Player.STATE_IDLE && player.mediaItemCount > 0) player.prepare()
        keepAwake.stop()
    }

    /** Play, skip or a new queue during the write opens the file again: not before it is whole. */
    override fun onPlaybackStateChanged(playbackState: Int) = letGoIfReading()

    private fun letGoIfReading() {
        val held = heldMediaStoreId ?: return
        // Stopped, or everything was read and closed.
        if (player.playbackState == Player.STATE_IDLE || player.playbackState == Player.STATE_ENDED) return
        if (!isCurrent(held) && !isReadAhead(held)) return
        isWaiting = true
        if (player.playWhenReady) keepAwake.start()
        player.stop()
    }

    private fun isCurrent(mediaStoreId: Long) = player.currentMediaItem?.let(::fileOf) == mediaStoreId

    /** Near the end of a song the player already reads the next one. */
    private fun isReadAhead(mediaStoreId: Long): Boolean {
        val next = player.nextMediaItemIndex
        if (next == C.INDEX_UNSET || fileOf(player.getMediaItemAt(next)) != mediaStoreId) return false
        val durationMs = player.duration
        return durationMs == C.TIME_UNSET || durationMs - player.currentPosition < READ_AHEAD_MS
    }

    private fun fileOf(item: MediaItem): Long? = item.mediaId.toLongOrNull()?.let(mediaStoreIdOf)

    companion object {
        /** Media3 reads at most 50 s ahead (DefaultLoadControl); the rest is time for the write. */
        const val READ_AHEAD_MS = 70_000L
    }
}

/** Keeps the phone from sleeping while the player, which does so when it plays, is stopped. */
interface KeepAwake {
    fun start()

    fun stop()
}
