package dev.musicplayer.music_player.bridge

import android.os.SystemClock
import android.util.Log
import dev.musicplayer.music_player.sound.SoundLevelTap
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Sends Flutter the levels of the sound that is heard, from start to stop. Stops by itself when
 * Flutter is gone: nobody receives them, or nobody has answered for [DEAD_AFTER_MS]. Main thread.
 */
class SoundLevelsBridge(
    private val tap: SoundLevelTap,
    private val events: SoundLevelsEvents,
    private val now: () -> Long = SystemClock::elapsedRealtime,
) : SoundLevelsHostApi {
    private val scope: CoroutineScope = MainScope()
    private var isStarted = false

    /** When the levels were sent that Flutter has not answered yet. New ones are left out until then. */
    private var unansweredSince: Long? = null

    private val onLevels: (DoubleArray) -> Unit = { levels -> scope.launch { send(levels) } }

    override fun startSoundLevels() {
        isStarted = true
        unansweredSince = null
        tap.watch(onLevels)
    }

    override fun stopSoundLevels() {
        isStarted = false
        tap.unwatch(onLevels)
    }

    private suspend fun send(levels: DoubleArray) {
        if (!isStarted) return
        unansweredSince?.let { since ->
            if (now() - since > DEAD_AFTER_MS) stopSoundLevels()
            return
        }
        unansweredSince = now()
        try {
            events.onSoundLevels(levels)
        } catch (e: BridgeError) {
            Log.w(TAG, "Nobody listens to the sound levels: ${e.message}")
            stopSoundLevels()
        }
        unansweredSince = null
    }

    fun release() {
        stopSoundLevels()
        scope.cancel()
    }

    private companion object {
        const val TAG = "SoundLevelsBridge"
        const val DEAD_AFTER_MS = 10_000L
    }
}
