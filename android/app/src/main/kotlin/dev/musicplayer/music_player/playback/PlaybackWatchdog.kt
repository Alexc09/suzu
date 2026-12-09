package dev.musicplayer.music_player.playback

import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import java.io.File
import java.io.IOException

/**
 * Watches ExoPlayer's playback thread ("ExoPlayer:Playback"), which plays the sound. Every
 * [CHECK_EVERY_MS] it hands that thread a no-op ("a ping") and looks whether the last one ran.
 * A thread that has not run a ping for [FreezeCheck.LOG_AFTER_MS] is frozen: its whole stack is
 * logged once, with tag [TAG], so the next freeze on a phone shows where it is stuck. From
 * [FreezeCheck.UNFREEZE_AFTER_MS] on, [unfreeze] is called at each check, which tries to break the
 * loop (see the playback service); [onThawed] when the thread runs again. The check runs on its own thread, so a frozen playback thread or a
 * busy main thread can't stop it. Costs one tiny message every 2 s.
 */
class PlaybackWatchdog(
    private val playbackLooper: Looper,
    /** Speed, skip silence and effects, as one line. Called on the watchdog's thread. */
    private val describeState: () -> String,
    /** Called on the watchdog's thread at each check while the thread stays frozen. */
    private val unfreeze: () -> Unit,
    /** Called on the watchdog's thread when a frozen thread runs again. */
    private val onThawed: () -> Unit,
) {
    private val thread = HandlerThread(THREAD_NAME)
    private lateinit var handler: Handler
    private val playbackHandler = Handler(playbackLooper)
    private val check = FreezeCheck(SystemClock::elapsedRealtime) { ping -> playbackHandler.post(ping) }
    private var cpuAtLastCheck: CpuSample? = null
    private val tick = object : Runnable {
        override fun run() {
            val cpu = cpuSampleOfPlaybackThread()
            when (val step = check.onCheck()) {
                FreezeStep.None -> Unit
                is FreezeStep.Frozen -> logFrozen("Playback thread frozen for ${step.frozenMs} ms", cpuAtLastCheck, cpu)
                is FreezeStep.Unfreeze -> {
                    if (step.isFirst) Log.e(TAG, "Playback thread still frozen after ${step.frozenMs} ms: unfreezing it")
                    unfreeze()
                }
                is FreezeStep.Thawed -> {
                    Log.w(TAG, "Playback thread runs again after ${step.frozenMs} ms")
                    onThawed()
                }
            }
            cpuAtLastCheck = cpu
            handler.postDelayed(this, CHECK_EVERY_MS)
        }
    }

    fun start() {
        thread.start()
        handler = Handler(thread.looper)
        handler.postDelayed(tick, CHECK_EVERY_MS)
    }

    fun stop() {
        thread.quitSafely()
    }

    /** Logs the playback thread's stack now, for [reason] (Media3's own "stuck" error). Any thread. */
    fun logStackNow(reason: String) {
        logFrozen(reason, before = null, after = null)
    }

    private fun logFrozen(reason: String, before: CpuSample?, after: CpuSample?) {
        val playbackThread = playbackLooper.thread
        val cpu = if (before != null && after != null) {
            ", CPU ${after.cpuMs - before.cpuMs} ms in the last ${after.atMs - before.atMs} ms"
        } else {
            ""
        }
        val stack = FrozenThreadStack(playbackThread.name).apply { stackTrace = playbackThread.stackTrace }
        Log.e(TAG, "$reason. Thread ${playbackThread.name} is ${playbackThread.state}$cpu. ${describeState()}", stack)
    }

    /** The playback thread's CPU time so far, from /proc (null where it can't be read). */
    private fun cpuSampleOfPlaybackThread(): CpuSample? {
        val threadId = (playbackLooper.thread as? HandlerThread)?.threadId ?: return null
        return try {
            val cpuMs = ThreadCpuTime.parseMs(File("/proc/self/task/$threadId/stat").readText()) ?: return null
            CpuSample(SystemClock.elapsedRealtime(), cpuMs)
        } catch (e: IOException) {
            null
        }
    }

    private data class CpuSample(val atMs: Long, val cpuMs: Long)

    /** Carries the frozen thread's stack into the log, where R8's mapping file can read it back. */
    class FrozenThreadStack(threadName: String) : Throwable("Stack of $threadName")

    companion object {
        const val TAG = "PlaybackWatchdog"
        private const val THREAD_NAME = "PlaybackWatchdog"
        const val CHECK_EVERY_MS = 2_000L
    }
}

/** What one check found. */
sealed interface FreezeStep {
    data object None : FreezeStep

    /** Frozen long enough to log, the first time in this freeze. */
    data class Frozen(val frozenMs: Long) : FreezeStep

    /** Frozen long enough to try to break it ([isFirst]: the first try in this freeze). */
    data class Unfreeze(val frozenMs: Long, val isFirst: Boolean) : FreezeStep

    /** Ran a ping again after a freeze that was logged. */
    data class Thawed(val frozenMs: Long) : FreezeStep
}

/**
 * The watchdog's rule, apart from its threads. [onCheck] sends a ping with [post] when none is out,
 * and otherwise says how long the one that is out has waited. A freeze is logged once, however
 * long it lasts; the unfreeze is tried again at each check, in case the first try was swallowed.
 */
class FreezeCheck(
    private val nowMs: () -> Long,
    private val post: (Runnable) -> Boolean,
) {
    @Volatile
    private var answeredPing = 0
    private var sentPing = 0
    private var sentAtMs = 0L
    private var isPingOut = false
    private var isLogged = false
    private var isUnfreezeAsked = false

    fun onCheck(): FreezeStep {
        val now = nowMs()
        if (isPingOut && answeredPing == sentPing) {
            val wasFrozen = isLogged || isUnfreezeAsked
            val frozenMs = now - sentAtMs
            isPingOut = false
            isLogged = false
            isUnfreezeAsked = false
            sendPing(now)
            return if (wasFrozen) FreezeStep.Thawed(frozenMs) else FreezeStep.None
        }
        if (!isPingOut) {
            sendPing(now)
            return FreezeStep.None
        }
        val frozenMs = now - sentAtMs
        // The stack first: it is what the next freeze must tell.
        if (frozenMs >= LOG_AFTER_MS && !isLogged) {
            isLogged = true
            return FreezeStep.Frozen(frozenMs)
        }
        if (frozenMs >= UNFREEZE_AFTER_MS) {
            val isFirst = !isUnfreezeAsked
            isUnfreezeAsked = true
            return FreezeStep.Unfreeze(frozenMs, isFirst)
        }
        return FreezeStep.None
    }

    private fun sendPing(now: Long) {
        val ping = sentPing + 1
        // A looper that is quitting takes no ping: nothing is out then.
        if (!post(Runnable { answeredPing = ping })) return
        sentPing = ping
        sentAtMs = now
        isPingOut = true
    }

    companion object {
        /** A handled message takes well under a second; 3 s without one is a freeze. */
        const val LOG_AFTER_MS = 3_000L

        /** Before Media3's own stuck-player error (10 s), which skips to the next song. */
        const val UNFREEZE_AFTER_MS = 6_000L
    }
}

/** Reads a thread's CPU time (user + system) from its /proc/<pid>/task/<tid>/stat line. */
object ThreadCpuTime {
    /** Linux counts CPU time in ticks of 10 ms (USER_HZ = 100) on Android. */
    private const val MS_PER_TICK = 10L
    private const val USER_TIME_FIELD = 11
    private const val SYSTEM_TIME_FIELD = 12

    fun parseMs(statLine: String): Long? {
        // The thread's name, in brackets, may hold spaces: count the fields after it.
        val fields = statLine.substringAfterLast(')').trim().split(' ')
        val userTicks = fields.getOrNull(USER_TIME_FIELD)?.toLongOrNull() ?: return null
        val systemTicks = fields.getOrNull(SYSTEM_TIME_FIELD)?.toLongOrNull() ?: return null
        return (userTicks + systemTicks) * MS_PER_TICK
    }
}
