package dev.musicplayer.music_player.songwrite

import java.util.concurrent.CancellationException

/**
 * The songs whose files are being written over right now. A write first empties the file, so whoever works something
 * out from a whole song waits here ([waitFor]) before it opens the file: half a song would fail, or give the chords of
 * a piece. Thread-safe.
 */
class SongsBeingWritten {
    private val lock = Object()

    /** How many writes each song has now, by MediaStore id. Changed with [lock]. */
    private val writes = HashMap<Long, Int>()

    /** Holds back everybody who comes to [waitFor] this song until [write] has ended, also when it fails. */
    fun <T> during(mediaStoreId: Long, write: () -> T): T {
        synchronized(lock) { writes.merge(mediaStoreId, 1, Int::plus) }
        try {
            return write()
        } finally {
            synchronized(lock) {
                writes.computeIfPresent(mediaStoreId) { _, count -> if (count > 1) count - 1 else null }
                lock.notifyAll()
            }
        }
    }

    /** Returns when nobody writes the song. [isCancelled] ends the wait with a [CancellationException]. */
    fun waitFor(mediaStoreId: Long, isCancelled: () -> Boolean) {
        while (true) {
            // Asked without the lock: it may take one of its own.
            val isGivenUp = isCancelled()
            synchronized(lock) {
                if (mediaStoreId !in writes) return
                if (isGivenUp) throw CancellationException("Cancelled")
                lock.wait(ASK_AGAIN_MS)
            }
        }
    }

    companion object {
        private const val ASK_AGAIN_MS = 200L

        /** The one of the process. */
        val inThisProcess = SongsBeingWritten()
    }
}
