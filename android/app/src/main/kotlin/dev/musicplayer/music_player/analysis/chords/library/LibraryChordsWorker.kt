package dev.musicplayer.music_player.analysis.chords.library

import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.os.Process
import android.provider.MediaStore
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import dev.musicplayer.music_player.analysis.chords.AnalyseChords
import dev.musicplayer.music_player.analysis.chords.ChordTurn
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.analysis.chords.SongChords
import dev.musicplayer.music_player.analysis.job.AndroidProcessEnds
import dev.musicplayer.music_player.analysis.job.AnalysisJobPlan
import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import dev.musicplayer.music_player.analysis.job.AnalysisJobScheduler
import dev.musicplayer.music_player.analysis.job.LibraryWorkPriority
import dev.musicplayer.music_player.analysis.job.MeasuredSong
import dev.musicplayer.music_player.analysis.job.ProcessEnds
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.library.AudioPermission
import java.io.IOException
import java.util.concurrent.CancellationException
import java.util.concurrent.Executors
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.conflate
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext

/** Who goes before the run over all songs. */
class LibraryChordsOthers(
    /** The user waits for the chords of a song. */
    val isUserSongWaiting: StateFlow<Boolean>,
    /** The song analysis has songs to do and runs, or will in a moment. */
    val isSongAnalysisAtWork: Flow<Boolean>,
) {
    companion object {
        fun inThisProcess(context: Context) = LibraryChordsOthers(
            ChordWork.jobs(context).isBusy,
            isSongAnalysisAtWork(context, AnalysisJobRepository.get(context)),
        )

        /** Not while it is paused, or has ended with songs left (its models or its permission are missing). */
        fun isSongAnalysisAtWork(context: Context, analysis: AnalysisJobRepository): Flow<Boolean> =
            combine(analysis.state, AnalysisJobScheduler(context, analysis).isScheduled()) { state, isScheduled ->
                isScheduled && AnalysisJobPlan.next(state) != null
            }.distinctUntilChanged()
    }
}

/**
 * Works out the chords of the run's songs one at a time, until none is left, the user stops it or WorkManager stops it
 * (charger unplugged, time limit); then WorkManager runs it again and it goes on.
 *
 * It gives way in the middle of a song to a song the user opens and to the song analysis, and waits here until they
 * are done: a worker that ended could not become a foreground service again while the app is in the background.
 */
class LibraryChordsWorker @JvmOverloads constructor(
    context: Context,
    params: WorkerParameters,
    private val repository: LibraryChordsRepository = LibraryChordsRepository.get(context),
    private val others: LibraryChordsOthers = LibraryChordsOthers.inThisProcess(context),
    private val turn: ChordTurn = ChordWork.turn,
    private val processEnds: ProcessEnds = AndroidProcessEnds(context),
    private val analyse: AnalyseChords = { uri, model, unfinished, onProgress, isCancelled ->
        ChordWork.analyser(context).analyse(Uri.parse(uri), model, unfinished, onProgress, isCancelled)
    },
) : CoroutineWorker(context, params) {
    /** Null until it is known. */
    private val isSongAnalysisAtWork = MutableStateFlow<Boolean?>(null)

    override suspend fun doWork(): Result {
        if (!AudioPermission.isGranted(applicationContext)) {
            Log.w(TAG, "No audio permission: songs stay in the run until the app runs again")
            return Result.success()
        }
        // A stopped worker still leaves its song; its follower waits here.
        return oneAtATime.withLock {
            repository.countDeathOnSong(processEnds)?.let { (id, end) ->
                Log.w(TAG, "The app ended ($end) during song $id, given up: ${id in repository.state.value.givenUp}")
            }
            coroutineScope {
                val helpers = launch {
                    launch { others.isSongAnalysisAtWork.collect { isSongAnalysisAtWork.value = it } }
                    launch { notify() }
                }
                workThroughSongs().also { helpers.cancel() }
            }
        }
    }

    private suspend fun notify() = coroutineScope {
        val notification = LibraryChordsNotification(applicationContext)
        launch { notification.followLanguage(this@LibraryChordsWorker) }
        var wasPromoted: Boolean? = null
        combine(repository.state, isSongAnalysisAtWork) { state, isAfter -> LibraryChordsNotification.lookOf(state, isAfter == true) }
            .distinctUntilChanged()
            .conflate()
            .collect { look ->
                val isPromoted = notification.tryPromote(this@LibraryChordsWorker, look ?: return@collect)
                if (isPromoted != wasPromoted) {
                    Log.i(TAG, if (isPromoted) "Runs as a foreground service" else "Runs without a foreground service: ${notification.lastRefusal}")
                    wasPromoted = isPromoted
                }
                delay(WorkNotification.MIN_UPDATE_MS)
            }
    }

    private suspend fun workThroughSongs(): Result {
        Executors.newSingleThreadExecutor { work -> Thread(work, THREAD_NAME) }.asCoroutineDispatcher().use { thread ->
            while (!isStopped) {
                combine(others.isUserSongWaiting, isSongAnalysisAtWork) { isUserWaiting, isAnalysing -> !isUserWaiting && isAnalysing == false }
                    .first { it }
                val outcome = withContext(thread) {
                    Process.setThreadPriority(LibraryWorkPriority.now(applicationContext))
                    try {
                        // Whoever has the turn may take long: no song is taken before.
                        turn.take(::mustGiveWay, ::workOnNextSong)
                    } catch (e: CancellationException) {
                        Outcome.GO_ON
                    }
                }
                when (outcome) {
                    Outcome.GO_ON -> Unit
                    Outcome.NO_SONG_LEFT -> return Result.success()
                    Outcome.NOT_WRITTEN -> return Result.retry()
                }
            }
        }
        return Result.retry()
    }

    private enum class Outcome { GO_ON, NO_SONG_LEFT, NOT_WRITTEN }

    private fun mustGiveWay() = isStopped || others.isUserSongWaiting.value || isSongAnalysisAtWork.value != false

    /** With the turn, to the end: a song the user opens then finds what is known about it. */
    private fun workOnNextSong(): Outcome {
        if (mustGiveWay()) return Outcome.GO_ON
        val taken = repository.takeNextOrEnd(Process.myPid(), System.currentTimeMillis()) ?: return Outcome.NO_SONG_LEFT
        val id = taken.song.mediaStoreId
        val isFromStart = taken.unfinished.rhythm == null
        // nanoTime stands still while the phone is asleep, so a sleep is not counted as work.
        val started = System.nanoTime()
        try {
            val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id).toString()
            val chords = analyse(uri, taken.model, taken.unfinished, {}) { repository.isTakenSongUnwanted || mustGiveWay() }
            val workMs = (System.nanoTime() - started) / NANOS_PER_MS
            val measured = MeasuredSong(workMs, taken.song.durationMs, isAppOpen = false).takeIf { isFromStart && workMs > 0 && it.musicMs > 0 }
            return save(id, chords, measured)
        } catch (e: CancellationException) {
            repository.putBack(isStoppedByAndroid = isStopped)
        } catch (e: Exception) {
            // One broken file must not stop the whole library.
            fail(id, e)
        } catch (e: OutOfMemoryError) {
            fail(id, e)
        }
        return Outcome.GO_ON
    }

    private fun save(id: Long, chords: SongChords, measured: MeasuredSong?): Outcome =
        try {
            val isSaved = repository.saveTaken(chords, measured)
            Log.i(TAG, "Song $id: ${chords.chords.size} chords, saved: $isSaved, work ${measured?.workMs} ms")
            Outcome.GO_ON
        } catch (e: IOException) {
            // The song stays in the run. WorkManager waits longer before each new try.
            Log.w(TAG, "The chords of song $id can't be written (storage full?): tries again later", e)
            Outcome.NOT_WRITTEN
        }

    private fun fail(id: Long, error: Throwable) {
        val isCounted = repository.failTaken()
        Log.w(TAG, "Song $id has no chords (counted: $isCounted)", error)
    }

    private companion object {
        const val TAG = "LibraryChordsWorker"
        const val THREAD_NAME = "library-chords"
        const val NANOS_PER_MS = 1_000_000L

        /** Held by the worker that works, in the whole process. */
        val oneAtATime = Mutex()
    }
}
