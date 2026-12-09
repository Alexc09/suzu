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
 * becomes a foreground service as soon as one is asked for: the user has just pressed a button, so Android allows it.
 * If it is stopped all the same, the song goes on from its last window when WorkManager starts the worker again.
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
     * Shows each new [ChordJobs.detailedStatus] in the notification, at most once a second: the status changes for
     * each percent, and a StateFlow keeps only the newest while this waits.
     */
    private suspend fun notify(jobs: ChordJobs) {
        val notification = ChordNotification(applicationContext)
        var wasPromoted: Boolean? = null
        jobs.detailedStatus.collect { status ->
            if (status == null) return@collect
            val isPromoted = notification.tryPromote(this, status)
            if (isPromoted != wasPromoted) {
                Log.i(TAG, if (isPromoted) "Runs as a foreground service" else "Runs without a foreground service: ${notification.lastRefusal}")
                wasPromoted = isPromoted
            }
            delay(MIN_UPDATE_MS)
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

        /** Android drops notification updates that come faster than a few each second. */
        const val MIN_UPDATE_MS = 1_000L
    }
}

/** The one [ChordJobs] of the process. */
object ChordWork {
    private const val TAG = "ChordWork"
    private const val WORK_NAME = "song-chords"
    private var shared: ChordJobs? = null

    @Synchronized
    fun jobs(context: Context): ChordJobs = shared ?: create(context.applicationContext).also { shared = it }

    private fun create(context: Context): ChordJobs {
        val analyser = ChordAnalyser(AudioDecoder(context), EssentiaBeatFinder(), TsumugiAssets(context.assets)) { ChordMiniNetwork(context.assets) }
        return ChordJobs(
            // Appended: a worker that is just ending would miss a song added now.
            schedule = {
                WorkManager.getInstance(context).enqueueUniqueWork(
                    WORK_NAME,
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                    OneTimeWorkRequestBuilder<ChordWorker>().build(),
                )
            },
            analyse = { request, unfinished, onProgress, isCancelled ->
                val started = System.nanoTime()
                analyser.analyse(Uri.parse(request.uri), request.model, unfinished, onProgress, isCancelled).also {
                    Log.i(TAG, "Song ${request.songId}: ${it.chords.size} chords, ${request.model} in ${(System.nanoTime() - started) / 1_000_000} ms")
                }
            },
            logFailure = { request, error -> Log.w(TAG, "Song ${request.songId} has no chords (${request.model})", error) },
        )
    }
}
