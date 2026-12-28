package dev.musicplayer.music_player.fullbackup

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/**
 * Works on one job at a time and without a line: another [start] is refused while one runs, also one of another kind that
 * shares the [turn]. The work lives only in memory. If Android ends the app's process, it is gone, and
 * [tellOfEarlierRun] cleans up what it left and makes [state] say what became of it.
 *
 * [note] always holds what [state] says, and gets it first, so an end is told until [forgetEnd], also by a later
 * process.
 *
 * [schedule] makes someone call [runWaiting] on a background thread ([OneAtATimeWorker]), or tells that nobody will.
 * [jobName] is for the log. Thread-safe. Every function waits for the disk.
 */
abstract class OneAtATimeJobs<Order : Any, State : JobState>(
    private val note: JobStateNote<State>,
    private val schedule: (onFailure: (Throwable) -> Unit) -> Unit,
    private val turn: FullBackupTurn,
    private val jobName: String,
    protected val logFailure: (String, Throwable?) -> Unit,
) {
    /** Who wants a job to end: the user, or anyone, Android too. */
    protected class StopSigns(val isStoppedByUser: () -> Boolean, val isStopped: () -> Boolean)

    private inner class Job(val order: Order) {
        @Volatile var isStoppedByUser = false
    }

    private val lock = Any()

    // All changed with [lock].
    private var waiting: Job? = null
    private var running: Job? = null
    private var isNoteRead = false

    /** The job that an earlier process did not end, until [tellOfEarlierRun] knows what became of it. */
    private var unended: State? = null

    /** The app's start and a worker that WorkManager starts again can come at the same moment. */
    private val lookingBack = Any()

    private val mutableState = MutableStateFlow<State?>(null)

    /** Null before the first job and after [forgetEnd]. An end stays here until then, also without a screen. */
    val state: StateFlow<State?> = mutableState.asStateFlow()

    /** [start] would be refused now: a job of this or another kind runs. */
    val isBusy: Boolean get() = turn.isTaken

    protected abstract fun firstStateOf(order: Order): State

    protected abstract fun stopped(order: Order): State

    protected abstract fun failed(order: Order, reason: String): State

    /** Does the whole job and returns its end. [onStep] gets few states, each of them running. */
    protected abstract fun work(order: Order, signs: StopSigns, onStep: (State) -> Unit): State

    /** Whether a cut-off job must be told differently after [step] than after [last]. Every other step is not noted. */
    protected open fun mustBeNoted(last: State?, step: State): Boolean = false

    /** The end of [order] is known, but not told yet: deletes what only the job needed. */
    protected abstract fun letGo(order: Order, end: State)

    /**
     * Deletes what earlier runs of the app left behind. The answer is asked for what to tell of the job that an earlier
     * run did not end, if there is one; null for nothing. [isNews] is false when it will not be asked.
     */
    protected abstract fun lookBack(isNews: Boolean): (unended: State?) -> State?

    /** Makes [state] the end that an earlier process noted, if nobody has seen it. Quick; only the first call does anything. */
    fun readNotedEnd() = synchronized(lock) {
        if (isNoteRead) return@synchronized
        isNoteRead = true
        val noted = note.read()
        if (noted is RunningJobState) unended = noted else mutableState.value = noted
    }

    /** False, and nothing of [order] is touched, while another job runs. An end that nobody has seen is forgotten. */
    fun start(order: Order): Boolean {
        synchronized(lock) {
            readNotedEnd()
            if (!turn.take(this)) return false
            unended = null
            waiting = Job(order)
            show(firstStateOf(order))
        }
        schedule(::notScheduled)
        return true
    }

    /** Nobody will work on the waiting job. */
    private fun notScheduled(error: Throwable) = synchronized(lock) {
        logFailure("The $jobName was not scheduled", error)
        endWaiting { failed(it, error.toString()) }
    }

    /**
     * For the user. A job that waits for its worker is stopped at once, one at work a moment later; one that is done
     * already still ends well. Nothing happens without a job.
     */
    fun stop() = synchronized(lock) {
        running?.isStoppedByUser = true
        endWaiting(::stopped)
    }

    private fun endWaiting(endOf: (Order) -> State) {
        val job = waiting ?: return
        waiting = null
        end(job, endOf(job.order))
    }

    /** With [lock]. */
    private fun end(job: Job, end: State) {
        letGo(job.order, end)
        // First, so that whoever hears of the end can start the next job.
        turn.release(this)
        show(end)
    }

    /** The user has seen how the job ended. One at work goes on. */
    fun forgetEnd() = synchronized(lock) {
        readNotedEnd()
        if (mutableState.value !is RunningJobState) show(null)
    }

    /**
     * Works on the waiting job. Without one it only looks back: a worker that WorkManager starts again in a new process
     * finds none. [isStopped]: Android wants the work to end; the job then was cut off.
     */
    fun runWaiting(isStopped: () -> Boolean) {
        // Not begun yet: WorkManager starts the worker again, and the job waits for that.
        if (isStopped()) return
        val job = synchronized(lock) {
            if (running != null) return
            waiting?.also {
                waiting = null
                running = it
            }
        } ?: return tellOfEarlierRun()
        val end = run(job, isStopped)
        synchronized(lock) {
            running = null
            end(job, end)
        }
    }

    private fun run(job: Job, isStopped: () -> Boolean): State =
        try {
            work(job.order, StopSigns({ job.isStoppedByUser }, { job.isStoppedByUser || isStopped() }), ::step)
        } catch (e: Throwable) {
            // Out of memory, for example. Without an end no other job could start.
            logFailure("The $jobName broke off", e)
            failed(job.order, e.toString())
        }

    private fun step(state: State) = synchronized(lock) {
        if (mustBeNoted(mutableState.value, state)) show(state) else mutableState.value = state
    }

    /**
     * For the app's start: deletes what earlier runs of the app left behind, and tells of a job that one of them did not
     * end, once. Can take long, as the folder may be one of a cloud app.
     */
    fun tellOfEarlierRun(): Unit = synchronized(lookingBack) {
        readNotedEnd()
        val isNews = mutableState.value == null
        val whatBecameOf = lookBack(isNews)
        if (!isNews) return@synchronized
        synchronized(lock) {
            val earlier = unended
            unended = null
            // A new job was started meanwhile: the old one is no news any more.
            if (mutableState.value != null) return@synchronized
            val end = whatBecameOf(earlier)
            if (end != null) show(end) else if (earlier != null) note.write(null)
        }
    }

    /** With [lock], so that the disk gets the states in the same order. */
    private fun show(state: State?) {
        note.write(state)
        mutableState.value = state
    }
}
