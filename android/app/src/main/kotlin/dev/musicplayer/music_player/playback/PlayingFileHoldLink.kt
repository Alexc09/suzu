package dev.musicplayer.music_player.playback

import android.content.Context
import android.os.PowerManager
import dev.musicplayer.music_player.songwrite.SongFileUsers
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking

/**
 * Lets the tag editor hold the playback service's player ([PlayingFileHold]). One per process, like
 * [SleepControlsLink]; without a running service there is nothing to hold.
 */
class PlayingFileHoldLink(private val mainThread: CoroutineDispatcher = Dispatchers.Main) : SongFileUsers {
    private var target: PlayingFileHold? = null

    /** On the main thread, like [unlink]. */
    fun link(target: PlayingFileHold) {
        this.target = target
    }

    fun unlink(target: PlayingFileHold) {
        if (this.target !== target) return
        target.release()
        this.target = null
    }

    /** Off the main thread: waits for it twice. */
    override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T {
        runBlocking(mainThread) { target?.hold(mediaStoreId) }
        try {
            return write()
        } finally {
            runBlocking(mainThread) { target?.release() }
        }
    }

    companion object {
        val inThisProcess = PlayingFileHoldLink()
    }
}

/** A wake lock that ends by itself if a write never does. */
class WakeLockKeepAwake(context: Context) : KeepAwake {
    private val lock = context.getSystemService(PowerManager::class.java)
        .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "music_player:song-write")
        .apply { setReferenceCounted(false) }

    override fun start() = lock.acquire(LIMIT_MS)

    override fun stop() = lock.release()

    private companion object {
        const val LIMIT_MS = 60_000L
    }
}
