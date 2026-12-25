package dev.musicplayer.music_player.analysis.job

import android.content.ContentUris
import android.content.Context
import android.net.Uri
import android.os.Process
import android.provider.MediaStore
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.ModelsMissingException
import dev.musicplayer.music_player.analysis.NonFiniteAnalysisException
import dev.musicplayer.music_player.analysis.SongPart
import dev.musicplayer.music_player.analysis.SongTooShortException
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.songwrite.SongsBeingWritten
import dev.musicplayer.music_player.sound.SongLoudnessStore
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.IOException
import java.util.concurrent.CancellationException
import java.util.concurrent.Executors

/**
 * Analyses the queued songs one at a time until the queue is empty, the user pauses, or
 * WorkManager stops it (charger unplugged, time limit); then WorkManager runs it again later and
 * it goes on with the next song. Songs are analysed on one low-priority thread, with BPM/key on a
 * second one alongside EffNet and Whisper, so playback and the screen keep their CPU.
 *
 * Priority: on battery both threads run at [Process.THREAD_PRIORITY_BACKGROUND] (10); while the
 * phone is plugged in one step above it (9), still below normal apps. The choice is made again
 * before each song. Which cores the job gets is decided by Android per process, not by this
 * priority: on a Galaxy S23 with the screen off the app's process is in the
 * "moderate" CPU set, the three small cores, and a fill-in takes 40-65 s; with the app open it
 * gets every core and takes 10-20 s. The second thread is what helps on the small cores.
 * Native threads take the priority of the thread that starts them: whisper.cpp
 * starts its threads for each song, ONNX Runtime once when EffNet loads.
 */
class AnalysisWorker @JvmOverloads constructor(
    context: Context,
    params: WorkerParameters,
    private val repository: AnalysisJobRepository = AnalysisJobRepository.get(context),
    private val engines: SongEngineFactory = SongEngineFactory(::ModelSongEngine),
    private val processEnds: ProcessEnds = AndroidProcessEnds(context),
    /** The user waits for the chords of a song. */
    private val isChordsWanted: StateFlow<Boolean> = ChordWork.jobs(context).isBusy,
    private val beingWritten: SongsBeingWritten = SongsBeingWritten.inThisProcess,
) : CoroutineWorker(context, params) {
    private val notification = AnalysisNotification(context)
    private val loudnessStore = SongLoudnessStore.inThisProcess(context)

    /** What the notification shows: the queue as it was when the song at work began. */
    private val stateAtWork = MutableStateFlow<AnalysisJobState?>(null)

    override suspend fun doWork(): Result {
        if (!AudioPermission.isGranted(applicationContext)) {
            Log.w(TAG, "No audio permission: songs stay queued until the app runs again")
            return Result.success()
        }
        // A stopped worker finishes its song first (pause, another charging rule); its follower waits here, or
        // it would analyse the same song beside it with a second set of models.
        return oneAtATime.withLock {
            coroutineScope {
                val notifying = launch {
                    launch { notification.keepRight(this@AnalysisWorker) }
                    launch { showEachSong() }
                }
                analyseQueue().also { notifying.cancel() }
            }
        }
    }

    /** The songs before the one at work; the next one asks for the foreground service again if Android refused it. */
    private suspend fun showEachSong() {
        var isForeground: Boolean? = null
        WorkNotification.showEach(stateAtWork) { state ->
            val promoted = notification.tryPromote(this, state) { repository.musicLeftMs(state) }
            if (promoted != isForeground) {
                Log.i(TAG, if (promoted) "Runs as a foreground service" else "Runs without a foreground service: ${notification.lastRefusal}")
                isForeground = promoted
            }
        }
    }

    private suspend fun analyseQueue(): Result {
        repository.onWorkerStarted()
        repository.countDeathOnSong(processEnds)?.let { (id, end) ->
            Log.w(TAG, "The app ended ($end) during song $id: ${repository.state.value.deaths[id] ?: 0} counted, failed: ${id in repository.state.value.failed}")
        }
        val thread = Executors.newSingleThreadExecutor { work -> Thread(work, THREAD_NAME) }
        val dispatcher = thread.asCoroutineDispatcher()
        var openEngine: SongEngine? = null
        // On the engine's thread, also when the worker was stopped: a cancelled coroutine would skip this and keep the models.
        suspend fun freeModels() = withContext(NonCancellable + dispatcher) {
            openEngine?.close()
            openEngine = null
        }
        try {
            while (!isStopped) {
                // The user waits for a song's chords, so they go first; a song already being analysed is finished.
                if (isChordsWanted.value) {
                    // Detailed chords take minutes and much memory themselves; loading the models again takes a moment.
                    freeModels()
                    isChordsWanted.first { !it }
                }
                val state = repository.stateWithNextOrEnd() ?: break
                val id = AnalysisJobPlan.next(state)!!
                val parts = AnalysisJobPlan.partsOf(state, id)
                // Before each song, so the notification names the song being analysed now.
                stateAtWork.value = state
                priority = LibraryWorkPriority.now(applicationContext)
                val engine = openEngine ?: engines.create(applicationContext) { priority }.also { openEngine = it }
                try {
                    withContext(dispatcher) {
                        Process.setThreadPriority(priority)
                        // A crash in native code can't be caught: the next process finds this note.
                        repository.setSongAtWork(SongAtWork(id, Process.myPid(), System.currentTimeMillis()))
                        try {
                            analyseOne(engine, id, parts, isFillIn = id in state.fillIn)
                        } finally {
                            repository.setSongAtWork(null)
                        }
                    }
                } catch (e: ModelsMissingException) {
                    Log.e(TAG, "Analysis models are missing", e)
                    return Result.failure()
                } catch (e: ResultNotWrittenException) {
                    // The song stays in the queue. WorkManager waits longer before each new try.
                    Log.w(TAG, "The result of song $id can't be written (storage full?): tries again later", e)
                    return Result.retry()
                }
            }
        } finally {
            freeModels()
            dispatcher.close()
        }
        return Result.success()
    }

    private fun analyseOne(engine: SongEngine, mediaStoreId: Long, parts: Set<SongPart>, isFillIn: Boolean) {
        try {
            beingWritten.waitFor(mediaStoreId) { isStopped }
            val screenBefore = AppOnScreen.inThisProcess.now()
            val loadNsBefore = engine.loadNs
            // nanoTime stands still while the phone is asleep, so a sleep is not counted as work.
            val started = System.nanoTime()
            val song = engine.analyse(uriOf(mediaStoreId), parts)
            val workNs = System.nanoTime() - started - (engine.loadNs - loadNsBefore)
            // Only full analyses have tags: a fill-in says nothing about their speed.
            val measured = song.tags?.let {
                MeasuredSong.of(workNs / NANOS_PER_MS, it.audioDurationMs, screenBefore, AppOnScreen.inThisProcess.now())
            }
            val isSaved = try {
                repository.saveResult(
                    mediaStoreId,
                    SongAnalysisCodec.encode(song),
                    isFillIn,
                    SongPart.toMask(song.failedParts.keys),
                    measured,
                ) {
                    // Playback levels songs from this store, also while Flutter is not running.
                    if (song.extras.loudnessVersion > 0) loudnessStore.saveMeasured(mediaStoreId, song.extras.loudnessLufs)
                }
            } catch (e: IOException) {
                throw ResultNotWrittenException(e)
            }
            if (!isSaved) {
                Log.i(TAG, "Song $mediaStoreId changed while it was analysed: its result is dropped")
                return
            }
            if (song.failedParts.isNotEmpty()) {
                Log.w(TAG, "Song $mediaStoreId: ${song.failedParts.entries.joinToString { "${it.key} ${it.value}" }}; tried again after an app update")
            }
            val tags = song.tags?.timings
            Log.i(
                TAG,
                "Song $mediaStoreId ${if (isFillIn) "filled in" else "analysed"} in ${(System.nanoTime() - started) / NANOS_PER_MS} ms " +
                    "at priority $priority " +
                    "(decode ${song.decodeMs}, effnet ${tags?.effnetMs}, language ${song.extrasMs - song.tempoKeyMs}, " +
                    "tempo/key ${song.tempoKeyMs}, loudness ${song.loudnessMs}; " +
                    "language ${song.extras.language?.code} ${song.extras.language?.probability}; " +
                    "bpm ${song.extras.tempoKey?.bpm} key ${song.extras.tempoKey?.key}; " +
                    "loudness ${song.extras.loudnessLufs} LUFS)",
            )
        } catch (e: ModelsMissingException) {
            throw e
        } catch (e: ResultNotWrittenException) {
            throw e
        } catch (e: CancellationException) {
            // Android stops the worker while the song's file is written: the song stays in the queue.
        } catch (e: AudioDecodeException) {
            markFailed(mediaStoreId, parts, e)
        } catch (e: SongTooShortException) {
            markFailed(mediaStoreId, parts, e)
        } catch (e: NonFiniteAnalysisException) {
            // Never handed to Flutter: NaN tags can't be saved, and one would block its whole batch.
            markFailed(mediaStoreId, parts, e)
        } catch (e: OutOfMemoryError) {
            // A very long song (an hour-long mix) does not fit in the app's memory at 16 kHz. Its
            // buffers are gone once this returns, so the job goes on with the next song.
            markFailed(mediaStoreId, parts, e)
        } catch (e: RuntimeException) {
            // One broken file must not stop the whole library (codec or ONNX Runtime errors).
            markFailed(mediaStoreId, parts, e)
        }
    }

    /**
     * A failed full analysis, or every part of a failed fill-in, is not tried again until the app is
     * updated ([AnalysisJobPlan.forgetFailuresOfOtherBuilds]). A failed fill-in saves nothing, so
     * its song keeps its old values. Tried again after the next app start ([AnalysisJobPlan.allowRetriesAtStart]):
     * a song whose file can't be opened now (an SD card that is out), and one in which Android finds no length, as
     * it would stay at 0:00. A changed one is tried again at once ([AnalysisJobRepository.songFilesChanged]).
     */
    private fun markFailed(mediaStoreId: Long, parts: Set<SongPart>, error: Throwable) {
        val uri = uriOf(mediaStoreId)
        val isUnreadable = !canOpen(uri)
        // Only an analysis that works out the tags measures the length.
        val missesLength = SongPart.TAGS in parts && hasNoLength(uri)
        Log.w(TAG, "Song $mediaStoreId could not be analysed (file opens: ${!isUnreadable}, length missing: $missesLength): ${error.javaClass.simpleName} ${error.message}")
        if (!repository.markFailed(mediaStoreId, isUnreadable || missesLength)) Log.i(TAG, "Song $mediaStoreId changed meanwhile: not counted as failed")
    }

    private fun canOpen(uri: Uri): Boolean =
        try {
            applicationContext.contentResolver.openFileDescriptor(uri, "r")?.use { true } ?: false
        } catch (e: IOException) {
            false
        } catch (e: RuntimeException) {
            false // MediaStore throws several kinds for a volume that is out or a file it won't give.
        }

    /** Whether Android gives 0 or nothing for the length of the song at [uri]. */
    private fun hasNoLength(uri: Uri): Boolean =
        try {
            applicationContext.contentResolver.query(uri, arrayOf(MediaStore.Audio.Media.DURATION), null, null, null)
                ?.use { it.moveToFirst() && it.getLong(0) <= 0 } ?: false
        } catch (e: RuntimeException) {
            false // As in canOpen.
        }

    private fun uriOf(mediaStoreId: Long): Uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)

    /** Thread priority for the current song; read by the BPM/key thread. */
    @Volatile private var priority = Process.THREAD_PRIORITY_BACKGROUND

    /** The storage did not take a song's result. */
    private class ResultNotWrittenException(cause: IOException) : Exception(cause)

    private companion object {
        const val TAG = "AnalysisWorker"
        const val THREAD_NAME = "song-analysis"

        /** Held by the worker that analyses, in the whole process. */
        val oneAtATime = Mutex()
        const val NANOS_PER_MS = 1_000_000L
    }
}
