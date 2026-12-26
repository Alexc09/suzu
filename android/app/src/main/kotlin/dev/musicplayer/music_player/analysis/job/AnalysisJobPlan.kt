package dev.musicplayer.music_player.analysis.job

import dev.musicplayer.music_player.analysis.SongPart

/** The background analysis job's saved state. Survives app restarts and reboots. */
data class AnalysisJobState(
    /** MediaStore ids still to analyse, in order. */
    val pending: List<Long> = emptyList(),
    /**
     * Songs in [pending] that already have their tags and only need some parts filled in
     * ([SongPart] mask). A song that needs its length has every part, as only a full analysis measures
     * it. Every other pending song gets a full analysis for its tags.
     */
    val fillIn: Map<Long, Int> = emptyMap(),
    /**
     * Songs whose full analysis failed in app build [failuresBuild]; not queued again in that build, unless the
     * user asks for it ([AnalysisJobPlan.addAgain]). Such a song stays here until it is analysed.
     */
    val failed: Set<Long> = emptySet(),
    /**
     * Parts ([SongPart] mask) that failed or came out empty (Whisper or the BPM/key detector gave
     * nothing, a silent song) in app build [failuresBuild], by song. They are not "done": the song
     * keeps its old values and Flutter keeps asking for them, but they are not tried again until
     * the app is updated, so a broken file never loops.
     */
    val failedParts: Map<Long, Int> = emptyMap(),
    /**
     * The songs of [failed] and [failedParts] that are tried again after the next app start: their file could not
     * even be opened then (an SD card that was out), or they have no length, which only the analysis measures.
     */
    val retryAtStart: Set<Long> = emptySet(),
    /** How often the app died while it analysed a waiting song ([AnalysisJobPlan.diedOn]), by song. */
    val deaths: Map<Long, Int> = emptyMap(),
    /** The app build (its install or update time) [failed], [failedParts] and [deaths] belong to. */
    val failuresBuild: Long = 0L,
    /** Full analyses finished in this run (analysed or failed). Fill-ins are not counted. */
    val doneCount: Int = 0,
    /** Full analyses in this run. A run starts when songs are added while none waits. */
    val totalCount: Int = 0,
    /** Fill-ins finished in this fill-in run (saved or failed); shown only in the notification. */
    val fillInDoneCount: Int = 0,
    /** Fill-ins in this fill-in run. It starts when fill-ins are added while none waits. */
    val fillInTotalCount: Int = 0,
    /**
     * Songs in the library, as Flutter counts them for Home's "72 of 75 songs analysed". 0 until
     * Flutter first sends it. Not shown since the notification counts the songs of this run.
     */
    val librarySongCount: Int = 0,
    val onlyWhileCharging: Boolean = true,
    val isPaused: Boolean = false,
    /** How fast this phone analyses songs, for the time left. Kept when a run ends or is cancelled. */
    val speeds: AnalysisSpeeds = AnalysisSpeeds(),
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

    /** Run it after the scheduled work, which is ending and takes no more songs. */
    APPEND,
}

/**
 * The song-analysis work WorkManager has waiting or running. [startCount] is how often WorkManager
 * has started it: each start that Android stops early (time limit, charger unplugged, app update)
 * adds one, and WorkManager then holds the next start back by a backoff that grows with it.
 */
data class ScheduledWork(val isRunning: Boolean, val startCount: Int)

/** The job's rules, free of Android so they can be unit tested. */
object AnalysisJobPlan {
    const val CRASHES_UNTIL_FAILED = 2
    const val UNKNOWN_DEATHS_UNTIL_FAILED = 5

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
     * The user wants [ids] analysed again: each waits for a full analysis afterwards, also a song that failed,
     * one that waited for a fill-in only, and one whose result was not taken yet. Ends a pause. What failed
     * stays noted until the song is done, so [cancel] leaves it as it was.
     */
    fun addAgain(state: AnalysisJobState, ids: List<Long>, onlyWhileCharging: Boolean): AnalysisJobState {
        val waitingFullAnalysis = state.pending.filterNot { it in state.fillIn }.toHashSet()
        val fresh = ids.distinct().filter { it !in waitingFullAnalysis }
        val withoutFillIns = remove(state, fresh)
        val isNewRun = waitingFullAnalysis.isEmpty()
        return withoutFillIns.copy(
            pending = withoutFillIns.pending + fresh,
            doneCount = if (isNewRun) 0 else state.doneCount,
            totalCount = (if (isNewRun) 0 else state.totalCount) + fresh.size,
            onlyWhileCharging = onlyWhileCharging,
            isPaused = false,
        )
    }

    /**
     * Adds fill-ins: songs that have their tags but miss [SongPart.LANGUAGE] ([languageIds]),
     * [SongPart.TEMPO_KEY] ([tempoKeyIds]) or [SongPart.LOUDNESS] ([loudnessIds]; also songs with
     * imported tags). Songs without a length ([lengthIds]) get every part again: that decodes the whole song,
     * which measures it. Fill-ins do not count in the run's done/total counts. Songs
     * already waiting for a full analysis, analysed but not yet taken, or known to fail are skipped.
     * A song already waiting for a fill-in gets the new parts added, so a new detector version does
     * not wait for the old fill-in queue to finish (it would save the song without the new part).
     * Parts that failed in this app build ([AnalysisJobState.failedParts]) are skipped.
     */
    fun addFillIn(
        state: AnalysisJobState,
        languageIds: List<Long>,
        tempoKeyIds: List<Long>,
        loudnessIds: List<Long>,
        waitingResults: Set<Long>,
        onlyWhileCharging: Boolean,
        lengthIds: List<Long> = emptyList(),
    ): AnalysisJobState {
        val waitingFullAnalysis = state.pending.filterNot { it in state.fillIn }
        val known = waitingFullAnalysis.toHashSet() + state.failed + waitingResults
        val masks = LinkedHashMap<Long, Int>(state.fillIn)
        fun addPart(ids: List<Long>, part: SongPart) = ids
            .filter { it !in known && (state.failedParts[it] ?: 0) and part.mask == 0 }
            .forEach { masks[it] = (masks[it] ?: 0) or part.mask }
        lengthIds
            .filter { it !in known && (state.failedParts[it] ?: 0) and SongPart.TAGS.mask == 0 }
            .forEach { masks[it] = SongPart.toMask(SongPart.ALL) }
        addPart(languageIds, SongPart.LANGUAGE)
        addPart(tempoKeyIds, SongPart.TEMPO_KEY)
        addPart(loudnessIds, SongPart.LOUDNESS)
        val fresh = masks.keys.filterNot { it in state.fillIn }
        val isNewRun = state.fillIn.isEmpty()
        return state.copy(
            pending = state.pending + fresh,
            fillIn = masks,
            fillInDoneCount = if (isNewRun) 0 else state.fillInDoneCount,
            fillInTotalCount = (if (isNewRun) 0 else state.fillInTotalCount) + fresh.size,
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

    /** Full analyses of songs without tags (or that the user wants analysed again) still waiting. */
    fun fullCount(state: AnalysisJobState): Int = state.pending.size - state.fillIn.size

    /**
     * [id] is finished. A song that was cancelled meanwhile does not count. [hasFailed]: nothing could
     * be worked out; a failed full analysis goes to [AnalysisJobState.failed], a failed fill-in
     * records all its parts as failed. [failedParts] (a [SongPart] mask): parts that failed or came
     * out empty while the rest was saved. [isRetriedAtStart]: it failed, and goes to
     * [AnalysisJobState.retryAtStart].
     */
    fun finished(
        state: AnalysisJobState,
        id: Long,
        hasFailed: Boolean,
        failedParts: Int = 0,
        isRetriedAtStart: Boolean = false,
    ): AnalysisJobState {
        if (id !in state.pending) return state
        val fillInMask = state.fillIn[id]
        val isFillIn = fillInMask != null
        val newlyFailedParts = failedParts or (if (hasFailed && isFillIn) fillInMask!! else 0)
        return state.copy(
            pending = state.pending - id,
            fillIn = state.fillIn - id,
            doneCount = if (isFillIn) state.doneCount else state.doneCount + 1,
            fillInDoneCount = if (isFillIn) state.fillInDoneCount + 1 else state.fillInDoneCount,
            failed = when {
                isFillIn -> state.failed
                hasFailed -> state.failed + id
                else -> state.failed - id
            },
            failedParts = if (newlyFailedParts == 0) state.failedParts
            else state.failedParts + (id to ((state.failedParts[id] ?: 0) or newlyFailedParts)),
            retryAtStart = if (hasFailed && isRetriedAtStart) state.retryAtStart + id else state.retryAtStart - id,
            deaths = state.deaths - id,
        )
    }

    /**
     * An earlier process ended ([end]) while it analysed [id]. A crash counts: after [CRASHES_UNTIL_FAILED] the song
     * has failed (never to be tried again at a start), or the app would crash on it at every start. An end by Android or the user says nothing about the
     * song. Where it is not sure which it was ([ProcessEnd.UNKNOWN]), only [UNKNOWN_DEATHS_UNTIL_FAILED] ends on the
     * same song count as a failure.
     */
    fun diedOn(state: AnalysisJobState, id: Long, end: ProcessEnd): AnalysisJobState {
        val limit = when (end) {
            ProcessEnd.CRASH -> CRASHES_UNTIL_FAILED
            ProcessEnd.UNKNOWN -> UNKNOWN_DEATHS_UNTIL_FAILED
            ProcessEnd.OTHER -> return state
        }
        if (id !in state.pending) return state
        val deaths = (state.deaths[id] ?: 0) + 1
        return if (deaths >= limit) finished(state, id, hasFailed = true) else state.copy(deaths = state.deaths + (id to deaths))
    }

    /**
     * Failures belong to one app build: after an update (a fix may have arrived) every failed song
     * and part is tried once more. Within a build only [allowRetriesAtStart], [songFilesChanged] and [addAgain]
     * let songs be tried again.
     */
    fun forgetFailuresOfOtherBuilds(state: AnalysisJobState, build: Long): AnalysisJobState =
        if (state.failuresBuild == build) state
        else state.copy(
            failed = emptySet(),
            failedParts = emptyMap(),
            retryAtStart = emptySet(),
            deaths = emptyMap(),
            failuresBuild = build,
        )

    /**
     * At an app start: the songs of [AnalysisJobState.retryAtStart] may be tried again (the SD card may be back, or
     * Android's decoder works now). Only once per start, so a file that never opens or decodes does not loop.
     */
    fun allowRetriesAtStart(state: AnalysisJobState): AnalysisJobState = state.copy(
        failed = state.failed - state.retryAtStart,
        failedParts = state.failedParts - state.retryAtStart,
        retryAtStart = emptySet(),
    )

    /**
     * The job tried to measure the song's loudness and got none, and the song does not wait to be
     * measured again. The state does not keep why: silent, too short, or a file that failed.
     */
    fun hasLoudnessFailed(state: AnalysisJobState, id: Long): Boolean {
        val hasFailed = id in state.failed || (state.failedParts[id] ?: 0) and SongPart.LOUDNESS.mask != 0
        return hasFailed && !(id in state.pending && SongPart.LOUDNESS in partsOf(state, id))
    }

    /** The songs whose [hasLoudnessFailed] differs between [before] and [now]. */
    fun loudnessFailureChanges(before: AnalysisJobState, now: AnalysisJobState): Set<Long> {
        if (before.failed === now.failed && before.failedParts === now.failedParts && before.pending === now.pending) {
            return emptySet()
        }
        return (before.failed + before.failedParts.keys + now.failed + now.failedParts.keys)
            .filterTo(HashSet()) { hasLoudnessFailed(now, it) != hasLoudnessFailed(before, it) }
    }

    fun cancel(state: AnalysisJobState): AnalysisJobState =
        state.copy(
            pending = emptyList(),
            fillIn = emptyMap(),
            doneCount = 0,
            totalCount = 0,
            fillInDoneCount = 0,
            fillInTotalCount = 0,
            isPaused = false,
        )

    /**
     * Takes [ids] out of the queue: they got their tags another way (a restored backup). They leave
     * the run's counts too, so the rest still adds up.
     */
    fun remove(state: AnalysisJobState, ids: List<Long>): AnalysisJobState {
        val removed = state.pending.toHashSet().apply { retainAll(ids.toHashSet()) }
        val fillInsRemoved = removed.count { it in state.fillIn }
        return state.copy(
            pending = state.pending.filterNot { it in removed },
            fillIn = state.fillIn - removed,
            totalCount = state.totalCount - (removed.size - fillInsRemoved),
            fillInTotalCount = state.fillInTotalCount - fillInsRemoved,
        )
    }

    /**
     * The files of [ids] changed, so what failed on the old ones may be tried once more. With another
     * sound ([isSoundSame] false) the songs leave the queue too: they may need other parts now.
     */
    fun songFilesChanged(state: AnalysisJobState, ids: List<Long>, isSoundSame: Boolean): AnalysisJobState {
        val changed = ids.toHashSet()
        return (if (isSoundSame) state else remove(state, ids)).copy(
            failed = state.failed - changed,
            failedParts = state.failedParts - changed,
            retryAtStart = state.retryAtStart - changed,
            deaths = state.deaths - changed,
        )
    }

    fun schedule(state: AnalysisJobState): AnalysisSchedule =
        if (state.pending.isEmpty() || state.isPaused) AnalysisSchedule.None
        else AnalysisSchedule.Run(requiresCharging = state.onlyWhileCharging)

    /**
     * Whether to keep or replace scheduled work. [scheduledWithCharging] is the charging rule the
     * scheduled work was given, or null when nothing is scheduled; [scheduled] is the unfinished
     * work WorkManager holds, or null. Waiting work that was started before is replaced with a fresh
     * request, so the job goes on now instead of after the backoff (up to 5 hours). Running work is
     * kept, so the worker is not stopped mid-song; one that has found no more songs ([isWorkerEnding])
     * gets a follower.
     */
    fun enqueuePolicy(
        scheduledWithCharging: Boolean?,
        run: AnalysisSchedule.Run,
        scheduled: ScheduledWork?,
        isWorkerEnding: Boolean = false,
    ): EnqueuePolicy = when {
        scheduledWithCharging != run.requiresCharging -> EnqueuePolicy.REPLACE
        scheduled != null && !scheduled.isRunning && scheduled.startCount > 0 -> EnqueuePolicy.REPLACE
        scheduled?.isRunning == true && isWorkerEnding -> EnqueuePolicy.APPEND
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
