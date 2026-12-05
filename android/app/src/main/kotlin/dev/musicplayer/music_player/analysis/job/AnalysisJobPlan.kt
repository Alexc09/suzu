package dev.musicplayer.music_player.analysis.job

/** The background analysis job's saved state. Survives app restarts and reboots. */
data class AnalysisJobState(
    /** MediaStore ids still to analyse, in order. */
    val pending: List<Long> = emptyList(),
    /** Songs that could not be analysed; they are never queued again. */
    val failed: Set<Long> = emptySet(),
    /** Songs finished in this run (analysed or failed). */
    val doneCount: Int = 0,
    /** Songs in this run. A run starts when songs are added to an empty queue. */
    val totalCount: Int = 0,
    val onlyWhileCharging: Boolean = true,
    val isPaused: Boolean = false,
)

/** What WorkManager should have scheduled for [AnalysisJobState]. */
sealed interface AnalysisSchedule {
    /** No work: nothing waits, or the user paused. */
    data object None : AnalysisSchedule

    data class Run(val requiresCharging: Boolean) : AnalysisSchedule
}

/** What the job is doing, as Flutter shows it. */
enum class JobActivity { IDLE, RUNNING, WAITING_FOR_CHARGING, PAUSED }

/** How to hand [AnalysisSchedule.Run] to WorkManager when the job may already be scheduled. */
enum class EnqueuePolicy {
    /** Keep the scheduled work (a running worker goes on with the next song). */
    KEEP,

    /** Replace it: the charging rule changed. */
    REPLACE,
}

/** The job's rules, free of Android so they can be unit tested. */
object AnalysisJobPlan {

    /**
     * Adds [ids] to the queue. Songs already waiting, analysed but not yet taken by Flutter
     * ([waitingResults]) or known to fail are skipped. Adding to an empty queue starts a new run.
     */
    fun add(state: AnalysisJobState, ids: List<Long>, waitingResults: Set<Long>, onlyWhileCharging: Boolean): AnalysisJobState {
        val known = state.pending.toHashSet() + state.failed + waitingResults
        val fresh = ids.distinct().filter { it !in known }
        val isNewRun = state.pending.isEmpty()
        return state.copy(
            pending = state.pending + fresh,
            doneCount = if (isNewRun) 0 else state.doneCount,
            totalCount = (if (isNewRun) 0 else state.totalCount) + fresh.size,
            onlyWhileCharging = onlyWhileCharging,
        )
    }

    /** The next song to analyse; null when nothing waits or the user paused. */
    fun next(state: AnalysisJobState): Long? = if (state.isPaused) null else state.pending.firstOrNull()

    /** [id] is finished. A song that was cancelled meanwhile does not count. */
    fun finished(state: AnalysisJobState, id: Long, hasFailed: Boolean): AnalysisJobState {
        if (id !in state.pending) return state
        return state.copy(
            pending = state.pending - id,
            doneCount = state.doneCount + 1,
            failed = if (hasFailed) state.failed + id else state.failed,
        )
    }

    fun cancel(state: AnalysisJobState): AnalysisJobState =
        state.copy(pending = emptyList(), doneCount = 0, totalCount = 0, isPaused = false)

    fun schedule(state: AnalysisJobState): AnalysisSchedule =
        if (state.pending.isEmpty() || state.isPaused) AnalysisSchedule.None
        else AnalysisSchedule.Run(requiresCharging = state.onlyWhileCharging)

    /**
     * Whether to keep or replace scheduled work. [scheduledWithCharging] is the charging rule the
     * scheduled work was given, or null when nothing is scheduled.
     */
    fun enqueuePolicy(scheduledWithCharging: Boolean?, run: AnalysisSchedule.Run): EnqueuePolicy =
        if (scheduledWithCharging == run.requiresCharging) EnqueuePolicy.KEEP else EnqueuePolicy.REPLACE

    /** [isWorkRunning]: WorkManager is running the worker now (its constraints are met). */
    fun activity(state: AnalysisJobState, isWorkRunning: Boolean): JobActivity = when {
        state.pending.isEmpty() -> JobActivity.IDLE
        state.isPaused -> JobActivity.PAUSED
        state.onlyWhileCharging && !isWorkRunning -> JobActivity.WAITING_FOR_CHARGING
        else -> JobActivity.RUNNING
    }
}
