package dev.musicplayer.music_player.playback

import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.Timeline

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

    /** The player loads on, or has just opened the next song's file and got its length. */
    override fun onIsLoadingChanged(isLoading: Boolean) = letGoIfReading()

    override fun onTimelineChanged(timeline: Timeline, reason: Int) = letGoIfReading()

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

    /**
     * Media3 opens the next song's file as soon as everything before it is loaded, and may open
     * several songs ahead when they are short. True when the player has the file open, or may open it
     * within the time of a write.
     */
    private fun isReadAhead(mediaStoreId: Long): Boolean {
        val timeline = player.currentTimeline
        val window = Timeline.Window()
        val current = player.currentMediaItemIndex
        val readUpToMs = maxOf(READ_AHEAD_MS, player.totalBufferedDuration) + WRITE_MS
        // A length that is not known counts as none: the next song may start at any time.
        var startsInMs = if (player.duration == C.TIME_UNSET) 0L else player.duration - player.currentPosition
        var index = nextIndex(timeline, current)
        while (index != C.INDEX_UNSET && index != current && startsInMs < readUpToMs) {
            if (fileOf(player.getMediaItemAt(index)) == mediaStoreId) return true
            timeline.getWindow(index, window)
            // Not opened itself yet, so nothing after it is either.
            if (window.isPlaceholder) return false
            if (window.durationMs != C.TIME_UNSET) startsInMs += window.durationMs
            index = nextIndex(timeline, index)
        }
        return false
    }

    /** The song that plays after the one at [index] by itself, in the shuffled and repeated order. */
    private fun nextIndex(timeline: Timeline, index: Int): Int =
        timeline.getNextWindowIndex(index, player.repeatMode, player.shuffleModeEnabled)

    private fun fileOf(item: MediaItem): Long? = item.mediaId.toLongOrNull()?.let(mediaStoreIdOf)

    companion object {
        /** Media3 loads on when less than this is loaded (DefaultLoadControl), in steps of 1 MB. */
        const val READ_AHEAD_MS = 50_000L

        /** Time for the write. */
        const val WRITE_MS = 20_000L
    }
}

/** Keeps the phone from sleeping while the player, which does so when it plays, is stopped. */
interface KeepAwake {
    fun start()

    fun stop()
}
