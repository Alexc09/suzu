package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.SongPart

/** The background analysis job's saved state. Survives app restarts and reboots. */
data class AnalysisJobState(
    /** MediaStore ids still to analyse, in order. */
    val pending: List<Long> = emptyList(),
    /**
     * Songs in [pending] that already have their tags and only need some parts filled in
     * ([SongPart] mask). Every other pending song gets a full analysis.
     */
    val fillIn: Map<Long, Int> = emptyMap(),
    /** Songs that could not be analysed; they are never queued again. */
    val failed: Set<Long> = emptySet(),
    /** Full analyses finished in this run (analysed or failed). Fill-ins are not counted. */
    val doneCount: Int = 0,
    /** Full analyses in this run. A run starts when songs are added while none waits. */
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

    /** Replace it: the charging rule changed, or the waiting work is held back by a backoff. */
    REPLACE,
}

/**
 * The song-analysis work WorkManager has waiting or running. [startCount] is how often WorkManager
 * has started it: each start that Android stops early (time limit, charger unplugged, app update)
 * adds one, and WorkManager then holds the next start back by a backoff that grows with it.
 */
data class ScheduledWork(val isRunning: Boolean, val startCount: Int)

/** The job's rules, free of Android so they can be unit tested. */
object AnalysisJobPlan {

    /**
     * Adds [ids] to the queue. Songs already waiting, analysed but not yet taken by Flutter
     * ([waitingResults]) or known to fail are skipped. Adding to an empty queue starts a new run.
     */
    fun add(state: AnalysisJobState, ids: List<Long>, waitingResults: Set<Long>, onlyWhileCharging: Boolean): AnalysisJobState {
        val known = state.pending.toHashSet() + state.failed + waitingResults
        val fresh = ids.distinct().filter { it !in known }
        val isNewRun = fullCount(state) == 0
        return state.copy(
            pending = state.pending + fresh,
            doneCount = if (isNewRun) 0 else state.doneCount,
            totalCount = (if (isNewRun) 0 else state.totalCount) + fresh.size,
            onlyWhileCharging = onlyWhileCharging,
        )
    }

    /**
     * Adds fill-ins: songs that have their tags but miss [SongPart.LANGUAGE] ([languageIds]),
     * [SongPart.TEMPO_KEY] ([tempoKeyIds]) or [SongPart.LOUDNESS] ([loudnessIds]; also songs with
     * imported tags). They do not count in the run's done/total counts. Songs
     * already waiting for a full analysis, analysed but not yet taken, or known to fail are skipped.
     * A song already waiting for a fill-in gets the new parts added, so a new detector version does
     * not wait for the old fill-in queue to finish (it would save the song without the new part).
     */
    fun addFillIn(
        state: AnalysisJobState,
        languageIds: List<Long>,
        tempoKeyIds: List<Long>,
        loudnessIds: List<Long>,
        waitingResults: Set<Long>,
        onlyWhileCharging: Boolean,
    ): AnalysisJobState {
        val waitingFullAnalysis = state.pending.filterNot { it in state.fillIn }
        val known = waitingFullAnalysis.toHashSet() + state.failed + waitingResults
        val masks = LinkedHashMap<Long, Int>(state.fillIn)
        languageIds.filter { it !in known }.forEach { masks[it] = (masks[it] ?: 0) or SongPart.LANGUAGE.mask }
        tempoKeyIds.filter { it !in known }.forEach { masks[it] = (masks[it] ?: 0) or SongPart.TEMPO_KEY.mask }
        loudnessIds.filter { it !in known }.forEach { masks[it] = (masks[it] ?: 0) or SongPart.LOUDNESS.mask }
        return state.copy(
            pending = state.pending + masks.keys.filterNot { it in state.fillIn },
            fillIn = masks,
            onlyWhileCharging = onlyWhileCharging,
        )
    }

    /** The next song to analyse; null when nothing waits or the user paused. */
    fun next(state: AnalysisJobState): Long? = if (state.isPaused) null else state.pending.firstOrNull()

    /** What to work out for pending song [id]. */
    fun partsOf(state: AnalysisJobState, id: Long): Set<SongPart> =
        state.fillIn[id]?.let(SongPart::fromMask) ?: SongPart.ALL

    /** Fill-ins still waiting. */
    fun fillInCount(state: AnalysisJobState): Int = state.fillIn.size

    private fun fullCount(state: AnalysisJobState): Int = state.pending.size - state.fillIn.size

    /**
     * [id] is finished. A song that was cancelled meanwhile does not count. A fill-in never fails:
     * the worker saves its parts as worked out with empty values instead, so it is not retried.
     */
    fun finished(state: AnalysisJobState, id: Long, hasFailed: Boolean): AnalysisJobState {
        if (id !in state.pending) return state
        val isFillIn = id in state.fillIn
        return state.copy(
            pending = state.pending - id,
            fillIn = state.fillIn - id,
            doneCount = if (isFillIn) state.doneCount else state.doneCount + 1,
            failed = if (hasFailed && !isFillIn) state.failed + id else state.failed,
        )
    }

    fun cancel(state: AnalysisJobState): AnalysisJobState =
        state.copy(pending = emptyList(), fillIn = emptyMap(), doneCount = 0, totalCount = 0, isPaused = false)

    fun schedule(state: AnalysisJobState): AnalysisSchedule =
        if (state.pending.isEmpty() || state.isPaused) AnalysisSchedule.None
        else AnalysisSchedule.Run(requiresCharging = state.onlyWhileCharging)

    /**
     * Whether to keep or replace scheduled work. [scheduledWithCharging] is the charging rule the
     * scheduled work was given, or null when nothing is scheduled; [scheduled] is the unfinished
     * work WorkManager holds, or null. Waiting work that was started before is replaced with a fresh
     * request, so the job goes on now instead of after the backoff (up to 5 hours). Running work is
     * kept, so the worker is not stopped mid-song.
     */
    fun enqueuePolicy(
        scheduledWithCharging: Boolean?,
        run: AnalysisSchedule.Run,
        scheduled: ScheduledWork?,
    ): EnqueuePolicy = when {
        scheduledWithCharging != run.requiresCharging -> EnqueuePolicy.REPLACE
        scheduled != null && !scheduled.isRunning && scheduled.startCount > 0 -> EnqueuePolicy.REPLACE
        else -> EnqueuePolicy.KEEP
    }

    /** [isWorkRunning]: WorkManager is running the worker now (its constraints are met). */
    fun activity(state: AnalysisJobState, isWorkRunning: Boolean): JobActivity = when {
        state.pending.isEmpty() -> JobActivity.IDLE
        state.isPaused -> JobActivity.PAUSED
        state.onlyWhileCharging && !isWorkRunning -> JobActivity.WAITING_FOR_CHARGING
        else -> JobActivity.RUNNING
    }
}
