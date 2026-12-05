package dev.musicplayer.music_player.playback

/** Why the current song changed. */
enum class SongChangeReason {
    /** The song ended and the next one started. */
    AUTO_ADVANCE,

    /** Repeat-one started the same song again. */
    REPEAT,

    /** The user jumped to another song (next, previous, a queue item). */
    USER_SKIP,

    /** The queue was replaced or the current song was removed. */
    QUEUE_CHANGED,
}

/**
 * Counts how long each song really played (pauses and seeks excluded) and reports it when the
 * song finishes or is skipped, for play stats. Pure: time comes from [nowMs].
 */
class PlayStatsTracker(
    private val nowMs: () -> Long,
    private val onCompleted: (songId: Long, playedMs: Long) -> Unit,
    private val onSkipped: (songId: Long, playedMs: Long) -> Unit,
) {
    private var currentSongId: Long? = null
    private var playedBeforeMs = 0L
    private var playingSinceMs: Long? = null

    /** Sets the song that is current when tracking starts, without reporting anything. */
    fun start(songId: Long?, isPlaying: Boolean) {
        currentSongId = songId
        playedBeforeMs = 0L
        playingSinceMs = if (isPlaying) nowMs() else null
    }

    fun onPlayingChanged(isPlaying: Boolean) {
        val since = playingSinceMs
        if (isPlaying && since == null) {
            playingSinceMs = nowMs()
        } else if (!isPlaying && since != null) {
            playedBeforeMs += nowMs() - since
            playingSinceMs = null
        }
    }

    fun onSongChanged(newSongId: Long?, reason: SongChangeReason) {
        val previousSongId = currentSongId
        val playedMs = takePlayedMs()
        if (previousSongId != null) {
            when (reason) {
                SongChangeReason.AUTO_ADVANCE, SongChangeReason.REPEAT ->
                    onCompleted(previousSongId, playedMs)
                SongChangeReason.USER_SKIP -> onSkipped(previousSongId, playedMs)
                // A song that never played is not a skip, e.g. a queue set while paused.
                SongChangeReason.QUEUE_CHANGED -> if (playedMs > 0) onSkipped(previousSongId, playedMs)
            }
        }
        currentSongId = newSongId
    }

    /** The last song of the queue finished (repeat off). */
    fun onQueueEnded() {
        val songId = currentSongId ?: return
        onCompleted(songId, takePlayedMs())
    }

    /** Returns the time played so far and starts counting again from zero. */
    private fun takePlayedMs(): Long {
        val now = nowMs()
        val playedMs = playedBeforeMs + (playingSinceMs?.let { now - it } ?: 0L)
        playedBeforeMs = 0L
        if (playingSinceMs != null) playingSinceMs = now
        return playedMs
    }
}
