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

/** One song that stopped being the current song. */
data class FinishedSong(
    val songId: Long,
    /** Wall-clock time it first started playing (or when it was reported, if it never played). */
    val startedAtMs: Long,
    /** Time it really played, pauses and seeks left out. */
    val playedMs: Long,
    val isCompleted: Boolean,
)

/**
 * Counts how long each song really played (pauses and seeks excluded) and reports it when the
 * song finishes or is skipped, for play stats. Pure: play time comes from [nowMs] (a clock that
 * does not jump, like elapsedRealtime), the start time from [wallClockMs].
 */
class PlayStatsTracker(
    private val nowMs: () -> Long,
    private val wallClockMs: () -> Long,
    private val onFinished: (FinishedSong) -> Unit,
) {
    private var currentSongId: Long? = null
    private var playedBeforeMs = 0L
    private var playingSinceMs: Long? = null
    private var startedAtWallMs: Long? = null

    /** Sets the song that is current when tracking starts, without reporting anything. */
    fun start(songId: Long?, isPlaying: Boolean) {
        currentSongId = songId
        playedBeforeMs = 0L
        playingSinceMs = if (isPlaying) nowMs() else null
        startedAtWallMs = if (isPlaying) wallClockMs() else null
    }

    fun onPlayingChanged(isPlaying: Boolean) {
        val since = playingSinceMs
        if (isPlaying && since == null) {
            playingSinceMs = nowMs()
            if (startedAtWallMs == null) startedAtWallMs = wallClockMs()
        } else if (!isPlaying && since != null) {
            playedBeforeMs += nowMs() - since
            playingSinceMs = null
        }
    }

    fun onSongChanged(newSongId: Long?, reason: SongChangeReason) {
        val previousSongId = currentSongId
        val startedAtMs = takeStartedAtMs()
        val playedMs = takePlayedMs()
        if (previousSongId != null) {
            when (reason) {
                SongChangeReason.AUTO_ADVANCE, SongChangeReason.REPEAT ->
                    report(previousSongId, startedAtMs, playedMs, isCompleted = true)
                SongChangeReason.USER_SKIP ->
                    report(previousSongId, startedAtMs, playedMs, isCompleted = false)
                // A song that never played is not a skip, e.g. a queue set while paused.
                SongChangeReason.QUEUE_CHANGED -> if (playedMs > 0) {
                    report(previousSongId, startedAtMs, playedMs, isCompleted = false)
                }
            }
        }
        currentSongId = newSongId
    }

    /** The last song of the queue finished (repeat off). */
    fun onQueueEnded() {
        val songId = currentSongId ?: return
        report(songId, takeStartedAtMs(), takePlayedMs(), isCompleted = true)
    }

    /**
     * The player is going away (the service stops): the current song counts as skipped if it
     * played at all, like a queue change, so its listening time is not lost.
     */
    fun finish() = onSongChanged(null, SongChangeReason.QUEUE_CHANGED)

    private fun report(songId: Long, startedAtMs: Long, playedMs: Long, isCompleted: Boolean) =
        onFinished(FinishedSong(songId, startedAtMs, playedMs, isCompleted))

    /** The current song's start time; the next song's starts when it plays (now, if playing). */
    private fun takeStartedAtMs(): Long {
        val wallNow = wallClockMs()
        val startedAtMs = startedAtWallMs ?: wallNow
        startedAtWallMs = if (playingSinceMs != null) wallNow else null
        return startedAtMs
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
