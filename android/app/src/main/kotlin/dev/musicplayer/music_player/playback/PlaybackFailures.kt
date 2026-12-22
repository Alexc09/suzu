package dev.musicplayer.music_player.playback

import java.util.concurrent.CopyOnWriteArraySet

/** A song the player could not play; [isSkipped]: the player moved on to the next song. */
data class SongFailure(val songId: Long, val isSkipped: Boolean)

/**
 * Songs the playback service could not play, for the Flutter bridge to tell the user. One per
 * process, like [PlayHistoryInbox]: the service and the bridge run in the same process.
 */
class PlaybackFailures {
    fun interface Listener {
        fun onSongFailed(failure: SongFailure)
    }

    private val listeners = CopyOnWriteArraySet<Listener>()

    fun addListener(listener: Listener) {
        listeners += listener
    }

    fun removeListener(listener: Listener) {
        listeners -= listener
    }

    fun report(failure: SongFailure) = listeners.forEach { it.onSongFailed(failure) }

    companion object {
        val inThisProcess = PlaybackFailures()
    }
}

/**
 * Where to go after the song at [failedIndex] failed: the next song (the first one with repeat
 * all, after the last), or null to stop. Stops once [failuresInARow] songs in a row failed and
 * every song of the queue was tried, so a queue of broken files never loops.
 */
object SkipAfterFailure {
    fun nextIndex(failedIndex: Int, songCount: Int, isRepeatAll: Boolean, failuresInARow: Int): Int? {
        if (songCount <= 1 || failuresInARow >= songCount) return null
        val next = failedIndex + 1
        return when {
            next < songCount -> next
            isRepeatAll -> 0
            else -> null
        }
    }
}

/**
 * After the watchdog unfroze the playback thread: a song plays on after its first freeze, and is
 * skipped like a failed song on a second freeze in the same play, so a song that always freezes
 * can't loop. A new play (another song, or the same song again) starts with no freeze counted, and so
 * does a minute of good playing ([TryAfterGoodPlaying]).
 */
class SecondFreezeRule(nowMs: () -> Long) {
    private val playsOn = TryAfterGoodPlaying(nowMs)
    private var frozenSongId: Long? = null

    /** The player moved to a song (another one, a repeat, or the same one picked again). */
    fun onSongStarted() {
        frozenSongId = null
    }

    /** The thread was unfrozen while [songId] played: true when it froze a moment ago in this play too. */
    fun isSecondFreeze(songId: Long?): Boolean {
        if (songId == null || songId != frozenSongId) playsOn.giveBack()
        frozenSongId = songId
        return !playsOn.take()
    }

    fun onIsPlayingChanged(isPlaying: Boolean) = playsOn.onIsPlayingChanged(isPlaying)
}
