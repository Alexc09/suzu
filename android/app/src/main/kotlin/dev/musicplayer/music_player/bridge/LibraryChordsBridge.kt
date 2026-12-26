package dev.musicplayer.music_player.bridge

import android.content.Context
import android.util.Log
import dev.musicplayer.music_player.analysis.chords.ChordJobs
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsOthers
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsPlan
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsRepository
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsScheduler
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsSong
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsState
import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/** Flutter's way to the run over all songs. The run goes on when this bridge is closed with its screen. */
class LibraryChordsBridge(
    context: Context,
    private val events: LibraryChordsEvents,
    private val repository: LibraryChordsRepository = LibraryChordsRepository.get(context),
    analysis: AnalysisJobRepository = AnalysisJobRepository.get(context),
    /** The songs the user opened: they too must hear of changed files. */
    private val userSongs: ChordJobs = ChordWork.jobs(context),
) : LibraryChordsHostApi {
    private val scheduler = LibraryChordsScheduler(context, repository)
    private val main = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    /** The calls in the order they came. */
    private val oneAtATime = Mutex()
    private val statuses: Flow<LibraryChordsStatusData> = combine(
        repository.state,
        repository.waitingCount,
        scheduler.isRunning(),
        LibraryChordsOthers.isSongAnalysisAtWork(context, analysis),
        ::statusOf,
    ).flowOn(Dispatchers.IO).distinctUntilChanged()

    init {
        main.launch {
            statuses.collect { status ->
                runCatching { events.onStatusChanged(status) }
                    .onFailure { Log.w(TAG, "Flutter did not take the status: ${it.message}") }
            }
        }
    }

    override suspend fun start(songs: List<LibraryChordsSongData>, model: ChordModelChoice, onlyWhileCharging: Boolean) = onDisk {
        val before = repository.state.value
        repository.start(songs.map { it.toAnalysis() }, model.toAnalysis(), onlyWhileCharging)
        val started = repository.state.value
        scheduler.apply()?.let { error ->
            // Or the run would look as if it were at work for ever.
            repository.update { if (it == started) before else it }
            throw error
        }
        Unit
    }

    override suspend fun follow(songs: List<LibraryChordsSongData>) = onDisk {
        repository.follow(songs.map { it.toAnalysis() })
        scheduler.apply()
        Unit
    }

    override suspend fun setOnlyWhileCharging(onlyWhileCharging: Boolean) = onDisk {
        repository.update { it.copy(onlyWhileCharging = onlyWhileCharging) }
        scheduler.apply()
        Unit
    }

    override suspend fun setAllowed(isAllowed: Boolean) = onDisk {
        repository.update { it.copy(isAllowed = isAllowed) }
        scheduler.apply()
        Unit
    }

    override suspend fun stop() = onDisk {
        repository.update(LibraryChordsPlan::stop)
        scheduler.apply()
        Unit
    }

    override suspend fun songFilesChanged(mediaStoreIds: List<Long>, isSoundSame: Boolean) = onDisk {
        userSongs.songFilesChanged(mediaStoreIds)
        repository.songFilesChanged(mediaStoreIds, isSoundSame)
        scheduler.apply()
        Unit
    }

    override suspend fun getStatus(): LibraryChordsStatusData = statuses.first()

    override suspend fun takeResults(maxCount: Long): List<LibraryChordsResultData> = onDisk {
        repository.results(maxCount.toInt()).map { (id, result) ->
            LibraryChordsResultData(id, result.durationMs, result.model.toBridge(), result.chords.toBridge())
        }
    }

    override suspend fun confirmResults(mediaStoreIds: List<Long>) = onDisk { repository.confirmResults(mediaStoreIds) }

    fun close() = main.cancel()

    private suspend fun <T> onDisk(work: () -> T): T = oneAtATime.withLock { withContext(Dispatchers.IO) { work() } }

    private fun LibraryChordsSongData.toAnalysis() = LibraryChordsSong(mediaStoreId, durationMs)

    companion object {
        private const val TAG = "LibraryChordsBridge"

        fun statusOf(state: LibraryChordsState, waitingCount: Int, isRunning: Boolean, isSongAnalysisAtWork: Boolean) = LibraryChordsStatusData(
            activity = when {
                LibraryChordsPlan.next(state) == null -> LibraryChordsActivity.IDLE
                state.onlyWhileCharging && !isRunning -> LibraryChordsActivity.WAITING_FOR_CHARGING
                isSongAnalysisAtWork -> LibraryChordsActivity.WAITING_FOR_SONG_ANALYSIS
                else -> LibraryChordsActivity.RUNNING
            },
            model = state.model.toBridge(),
            doneCount = state.doneCount.toLong(),
            totalCount = state.totalCount.toLong(),
            failedIds = state.failed.toList(),
            givenUpIds = state.givenUp.toList(),
            waitingResultCount = waitingCount.toLong(),
            fastWorkPerMusic = workPerMusic(state, ChordModel.FAST),
            detailedWorkPerMusic = workPerMusic(state, ChordModel.DETAILED),
        )

        private fun workPerMusic(state: LibraryChordsState, model: ChordModel): Double? =
            state.speeds[model]?.takeIf { it.isKnown }?.let { it.workMs.toDouble() / it.musicMs }
    }
}
