package dev.musicplayer.music_player.songwrite

import android.util.Log
import dev.musicplayer.music_player.bridge.BridgeError
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeoutOrNull

/** Who else may be reading a song's file while it is written over (the player). */
interface SongFileUsers {
    /** Runs [write] while nobody reads the song's file, and lets them go on after it, also when it fails. */
    fun <T> whileOff(mediaStoreId: Long, write: () -> T): T

    /** Nobody. */
    object None : SongFileUsers {
        override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T = write()
    }
}

/**
 * [then], and [startAgain] for who works something out from the song: it gets the song's MediaStore id before the write,
 * so that nothing read from now on is kept, and after it, for work that began again while the file was half written.
 * The app itself hears of the change only later, for many songs only after the last one.
 */
class TellSongWork(private val then: SongFileUsers, private val startAgain: (Long) -> Unit) : SongFileUsers {
    override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T {
        startAgain(mediaStoreId)
        try {
            return then.whileOff(mediaStoreId, write)
        } finally {
            startAgain(mediaStoreId)
        }
    }
}

/**
 * [then], after the app was told that the write comes now ([tell], a call to Flutter), so that it
 * can move the player to another song first. Without an answer (the screen closed) the write goes
 * on: [then] keeps the player off the file in any case. Not on the main thread.
 */
class TellAppFirst(
    private val then: SongFileUsers,
    private val mainThread: CoroutineDispatcher = Dispatchers.Main,
    private val longestWaitMs: Long = LONGEST_WAIT_MS,
    private val tell: suspend () -> Unit,
) : SongFileUsers {
    override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T {
        runBlocking(mainThread) {
            try {
                withTimeoutOrNull(longestWaitMs) { tell() }
            } catch (e: BridgeError) {
                Log.w(TAG, "Nobody to tell about the write: ${e.message}")
            }
        }
        return then.whileOff(mediaStoreId, write)
    }

    private companion object {
        const val TAG = "TellAppFirst"
        const val LONGEST_WAIT_MS = 3_000L
    }
}
