package dev.musicplayer.music_player.analysis.chords

import android.content.Context
import android.net.Uri
import android.os.Process
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.chords.library.LibraryChordsRepository
import dev.musicplayer.music_player.analysis.job.WorkNotification
import dev.musicplayer.music_player.system.onFailure
import java.util.concurrent.Executors
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * Runs [ChordJobs]. WorkManager keeps the app's process working while the app is in the background and no music plays
 * (a process without work is frozen there). The songs are only in memory: in a new process there is nothing to do.
 *
 * WorkManager stops ordinary work after about 10 minutes. Detailed chords of a long song take longer, so the worker
 * becomes a foreground service as soon as chords are asked for, Fast too (the user sees every song in the
 * notification): the user has just pressed a button, so Android allows it. If Android refuses (the app is in the
 * background), the worker runs as ordinary work; if it is stopped, the song goes on from its last window when
 * WorkManager starts the worker again. The notification goes when the worker ends, after the last song.
 */
class ChordWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val jobs = ChordWork.jobs(applicationContext)
        return coroutineScope {
            val notifying = launch { notify(jobs) }
            runJobs(jobs)
            notifying.cancel()
            if (isStopped) Result.retry() else Result.success()
        }
    }

    /**
     * Shows each new [ChordJobs.status] in the notification ([ChordNotification.lookOf]), at most once a second: the
     * status changes for each percent, and a StateFlow keeps only the newest while this waits. One notification for
     * all songs and models, so Fast then Detailed only changes its words.
     */
    private suspend fun notify(jobs: ChordJobs): Unit = coroutineScope {
        val notification = ChordNotification(applicationContext)
        launch { notification.keepRight(this@ChordWorker) }
        var wasPromoted: Boolean? = null
        jobs.status.collect { status ->
            val look = ChordNotification.lookOf(status) ?: return@collect
            val isPromoted = notification.tryPromote(this@ChordWorker, look)
            if (isPromoted != wasPromoted) {
                Log.i(TAG, if (isPromoted) "Runs as a foreground service" else "Runs without a foreground service: ${notification.lastRefusal}")
                wasPromoted = isPromoted
            }
            delay(WorkNotification.MIN_UPDATE_MS)
        }
    }

    private suspend fun runJobs(jobs: ChordJobs) {
        Executors.newSingleThreadExecutor { work -> Thread(work, "song-chords") }.asCoroutineDispatcher().use { thread ->
            withContext(thread) {
                // Below the app's own threads and the player's, so the sound does not stutter; the user waits for
                // this one, so it is above the library analysis. ONNX Runtime's threads take it over.
                Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT + 4 * Process.THREAD_PRIORITY_LESS_FAVORABLE)
                jobs.runAll { isStopped }
            }
        }
    }

    private companion object {
        const val TAG = "ChordWorker"
    }
}

/** The one [ChordJobs] of the process. */
object ChordWork {
    private const val TAG = "ChordWork"
    private const val WORK_NAME = "song-chords"
    private var shared: ChordJobs? = null
    private var sharedAnalyser: ChordAnalyser? = null

    /** Held by whoever works on a song's chords, in the whole process: two at once would need the memory twice. */
    val turn = ChordTurn()

    @Synchronized
    fun jobs(context: Context): ChordJobs = shared ?: create(context.applicationContext).also { shared = it }

    @Synchronized
    fun analyser(context: Context): ChordAnalyser = sharedAnalyser ?: context.applicationContext.let { app ->
        ChordAnalyser(AudioDecoder(app), EssentiaBeatFinder(), TsumugiAssets(app.assets)) { ChordMiniNetwork(app.assets) }
    }.also { sharedAnalyser = it }

    /** The analysis of any song of the library, for whoever has the [turn]. */
    fun analyseIn(context: Context): AnalyseChords {
        val analyse: AnalyseChords = { uri, model, unfinished, onProgress, isCancelled ->
            analyser(context).analyse(Uri.parse(uri), model, unfinished, onProgress, isCancelled)
        }
        return analyse.afterWrites()
    }

    private fun create(context: Context): ChordJobs {
        val analysis = UserSongAnalysis(turn, { LibraryChordsRepository.get(context) }, analyseIn(context))
        return ChordJobs(
            // Appended: a worker that is just ending would miss a song added now.
            schedule = { onFailure ->
                WorkManager.getInstance(context).enqueueUniqueWork(
                    WORK_NAME,
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                    OneTimeWorkRequestBuilder<ChordWorker>().build(),
                ).onFailure(onFailure)
            },
            analyse = { request, unfinished, onProgress, isCancelled ->
                val started = System.nanoTime()
                analysis.analyse(request, unfinished, onProgress, isCancelled).also {
                    Log.i(TAG, "Song ${request.songId}: ${it.chords.size} chords, ${request.model} in ${(System.nanoTime() - started) / 1_000_000} ms")
                }
            },
            logFailure = { request, error -> Log.w(TAG, "Song ${request.songId} has no chords (${request.model})", error) },
        )
    }
}
