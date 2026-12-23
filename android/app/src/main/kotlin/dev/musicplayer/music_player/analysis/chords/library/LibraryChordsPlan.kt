package dev.musicplayer.music_player.analysis.chords.library

import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.job.AnalysisSchedule
import dev.musicplayer.music_player.analysis.job.AnalysisSpeed
import dev.musicplayer.music_player.analysis.job.MeasuredSong
import dev.musicplayer.music_player.analysis.job.ProcessEnd
import kotlin.math.abs

/** One song that waits for its chords. [durationMs]: its length in the library, saved with its chords. */
data class LibraryChordsSong(val mediaStoreId: Long, val durationMs: Long)

/** The saved state of "Analyse chords for all songs". Survives app restarts and reboots. */
data class LibraryChordsState(
    val model: ChordModel = ChordModel.FAST,
    /** The songs of this run still to do, in order; the one at work stays in it until it is done. */
    val pending: List<LibraryChordsSong> = emptyList(),
    /** Songs of this run that are done, the failed ones too. Kept after the last one, so the app can say so. */
    val doneCount: Int = 0,
    /** Songs of this run without a result; not tried again before the user starts another run. */
    val failed: Set<Long> = emptySet(),
    /**
     * Songs on which the app ended again and again ([LibraryChordsPlan.diedOn]). No run of app build [build] takes
     * them again: each new try could end the app once more.
     */
    val givenUp: Set<Long> = emptySet(),
    /** How much the ends of the app during a song count against it, by song. */
    val deathPoints: Map<Long, Int> = emptyMap(),
    /** The app build [givenUp] and [deathPoints] belong to. */
    val build: Long = 0,
    /** The user's rule for the song analysis holds here too. */
    val onlyWhileCharging: Boolean = true,
    /** False while the AI features are off: the run waits, and goes on when they are on again. */
    val isAllowed: Boolean = true,
    /** How fast this phone works out chords with each model, for the time shown before a run. */
    val speeds: Map<ChordModel, AnalysisSpeed> = emptyMap(),
) {
    val totalCount get() = doneCount + pending.size
}

/** The rules of the run, free of Android so they can be unit tested. */
object LibraryChordsPlan {
    /** A crash twice, or any other end five times, gives a song up. */
    const val DEATH_POINTS_LIMIT = 10
    const val CRASH_POINTS = 5
    const val OTHER_END_POINTS = 2

    /** A rescan can read the same file's length a little differently (as in chords_repository.dart). */
    private const val SAME_LENGTH_TOLERANCE_MS = 1_000L

    /** A new run, in place of the one before. The user asked again, so songs that failed get another try. */
    fun start(state: LibraryChordsState, songs: List<LibraryChordsSong>, model: ChordModel, onlyWhileCharging: Boolean) = state.copy(
        model = model,
        pending = songs.distinctBy { it.mediaStoreId }.filter { it.mediaStoreId !in state.givenUp },
        doneCount = 0,
        failed = emptySet(),
        onlyWhileCharging = onlyWhileCharging,
    )

    /**
     * Follows the library while a run goes on: [songs] are all songs without chords now. Deleted ones leave, new ones
     * come last. Songs with a result the app has not taken yet ([waitingResults]) are done.
     */
    fun follow(state: LibraryChordsState, songs: List<LibraryChordsSong>, waitingResults: Set<Long>): LibraryChordsState {
        if (state.pending.isEmpty()) return state
        val wanted = songs.filter { it.mediaStoreId !in state.failed && it.mediaStoreId !in state.givenUp && it.mediaStoreId !in waitingResults }
            .associateBy { it.mediaStoreId }
        val kept = state.pending.mapNotNull { wanted[it.mediaStoreId] }
        val keptIds = kept.mapTo(HashSet()) { it.mediaStoreId }
        return state.copy(pending = kept + wanted.values.filter { it.mediaStoreId !in keptIds })
    }

    fun next(state: LibraryChordsState): LibraryChordsSong? = if (state.isAllowed) state.pending.firstOrNull() else null

    /** A song that has left the run meanwhile does not count. */
    fun finished(state: LibraryChordsState, id: Long, hasFailed: Boolean, measured: MeasuredSong? = null): LibraryChordsState {
        if (state.pending.none { it.mediaStoreId == id }) return state
        return state.copy(
            pending = state.pending.filter { it.mediaStoreId != id },
            doneCount = state.doneCount + 1,
            failed = if (hasFailed) state.failed + id else state.failed,
            deathPoints = state.deathPoints - id,
            speeds = if (measured == null) state.speeds
            else state.speeds + (state.model to (state.speeds[state.model] ?: AnalysisSpeed()).with(measured)),
        )
    }

    /**
     * An earlier process ended while it worked on [id]. Every end counts, not only a crash: a long song starts from
     * zero in a new process, and one that Android ends each time (memory) would otherwise be tried for ever.
     */
    fun diedOn(state: LibraryChordsState, id: Long, end: ProcessEnd): LibraryChordsState {
        if (state.pending.none { it.mediaStoreId == id }) return state
        val points = (state.deathPoints[id] ?: 0) + if (end == ProcessEnd.CRASH) CRASH_POINTS else OTHER_END_POINTS
        if (points < DEATH_POINTS_LIMIT) return state.copy(deathPoints = state.deathPoints + (id to points))
        return finished(state, id, hasFailed = true).let { it.copy(givenUp = it.givenUp + id) }
    }

    /** After an app update (a fix may have arrived) the songs given up may be tried again. */
    fun forgetDeathsOfOtherBuilds(state: LibraryChordsState, build: Long): LibraryChordsState =
        if (state.build == build) state else state.copy(givenUp = emptySet(), deathPoints = emptyMap(), build = build)

    /** The files changed: what went wrong with the old ones says nothing any more. */
    fun songFilesChanged(state: LibraryChordsState, ids: Collection<Long>): LibraryChordsState {
        val changed = ids.toHashSet()
        return state.copy(failed = state.failed - changed, givenUp = state.givenUp - changed, deathPoints = state.deathPoints - changed)
    }

    /** The result of [song] was of a file that has changed since: it is to be done again, first. Not after Stop. */
    fun doAgain(state: LibraryChordsState, song: LibraryChordsSong): LibraryChordsState =
        if (state.totalCount == 0 || state.pending.any { it.mediaStoreId == song.mediaStoreId }) state
        else state.copy(pending = listOf(song) + state.pending, doneCount = maxOf(0, state.doneCount - 1))

    /** The user pressed Stop. Songs that have their chords keep them. */
    fun stop(state: LibraryChordsState) = state.copy(pending = emptyList(), doneCount = 0, failed = emptySet())

    fun schedule(state: LibraryChordsState): AnalysisSchedule =
        if (next(state) == null) AnalysisSchedule.None else AnalysisSchedule.Run(requiresCharging = state.onlyWhileCharging)

    fun isSameLength(oneMs: Long, otherMs: Long) = abs(oneMs - otherMs) <= SAME_LENGTH_TOLERANCE_MS
}
