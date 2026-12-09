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
import kotlinx.coroutines.withContext

/**
 * Runs [ChordJobs]. WorkManager keeps the app's process working while the app is in the background and no music plays
 * (a process without work is frozen there). The songs are only in memory: in a new process there is nothing to do.
 */
class ChordWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val jobs = ChordWork.jobs(applicationContext)
        Executors.newSingleThreadExecutor { work -> Thread(work, "song-chords") }.asCoroutineDispatcher().use { thread ->
            withContext(thread) {
                // Below the app's own threads and the player's, so the sound does not stutter; the user waits for
                // this one, so it is above the library analysis. ONNX Runtime's threads take it over.
                Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT + 4 * Process.THREAD_PRIORITY_LESS_FAVORABLE)
                jobs.runAll { isStopped }
            }
        }
        return if (isStopped) Result.retry() else Result.success()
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
        val analyser = ChordAnalyser(AudioDecoder(context), EssentiaBeatFinder()) { ChordMiniNetwork(context.assets) }
        return ChordJobs(
            // Appended: a worker that is just ending would miss a song added now.
            schedule = {
                WorkManager.getInstance(context).enqueueUniqueWork(
                    WORK_NAME,
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                    OneTimeWorkRequestBuilder<ChordWorker>().build(),
                )
            },
            analyse = { request, onProgress, isCancelled ->
                val started = System.nanoTime()
                analyser.analyse(Uri.parse(request.uri), request.model, onProgress, isCancelled).also {
                    Log.i(TAG, "Song ${request.songId}: ${it.chords.size} chords, ${request.model} in ${(System.nanoTime() - started) / 1_000_000} ms")
                }
            },
            logFailure = { request, error -> Log.w(TAG, "Song ${request.songId} has no chords (${request.model})", error) },
        )
    }
}
