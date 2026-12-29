package dev.musicplayer.music_player.bridge

import android.util.Log
import dev.musicplayer.music_player.fullbackup.JobState
import dev.musicplayer.music_player.fullbackup.OneAtATimeJobs
import dev.musicplayer.music_player.fullbackup.RunningJobState
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/**
 * Tells Flutter each state of [jobs] in the right order, and passes on what Flutter wants of them. Main thread. The job
 * goes on when [scope] ends.
 */
class JobStateTeller<State : JobState, Data : Any>(
    private val jobs: OneAtATimeJobs<*, State>,
    private val scope: CoroutineScope,
    private val dataOf: suspend (State) -> Data,
    /** Returns when Flutter has taken it. */
    private val tell: suspend (Data) -> Unit,
) {
    /** Start, stop and forgetEnd, in the order they came. */
    private val oneAtATime = Mutex()

    private val telling = Mutex()

    /** The state that Flutter got last. */
    private var told: State? = null

    fun begin() {
        scope.launch { jobs.state.collect { tellNow() } }
    }

    /**
     * Runs [start] off the main thread, in turn with [stop] and [forgetEnd], and with a start of the other kind of job:
     * only the one that will run may take over its small backup.
     */
    suspend fun start(start: suspend () -> Boolean): Boolean = oneAtATime.withLock {
        STARTING.withLock { withContext(Dispatchers.IO) { start() } }
    }

    /** Returns after the end was told. */
    suspend fun stop() = oneAtATime.withLock {
        withContext(Dispatchers.IO) { jobs.stop() }
        jobs.state.first { it !is RunningJobState }
        tellNow()
    }

    suspend fun state(): Data? {
        withContext(Dispatchers.IO) { jobs.readNotedEnd() }
        // In turn with the messages, so that an older one never comes after this answer.
        return telling.withLock {
            val state = jobs.state.value
            told = state
            state?.let { dataOf(it) }
        }
    }

    suspend fun forgetEnd() = oneAtATime.withLock { withContext(Dispatchers.IO) { jobs.forgetEnd() } }

    /**
     * Sends the newest state unless Flutter has it. Never the one a caller has seen: by the time it is this caller's
     * turn, an end may have been sent, and a step must not follow it.
     */
    private suspend fun tellNow() = telling.withLock {
        val state = jobs.state.value
        // By identity: two jobs can end alike.
        if (state == null || state === told) return@withLock
        told = state
        try {
            tell(dataOf(state))
        } catch (e: BridgeError) {
            // Flutter does not listen (yet); it asks for the state when it does.
            told = null
            Log.w(TAG, "State not delivered: ${e.message}")
        }
    }

    private companion object {
        const val TAG = "JobStateTeller"

        /** For all jobs of the process. */
        val STARTING = Mutex()
    }
}
