package dev.musicplayer.music_player.songfile

import android.content.Context
import android.os.Process
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import java.util.concurrent.Executors
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.withContext

/**
 * Runs [SongFileJobs], so a save goes on while the app is in the background or swiped away. The save is only in
 * memory: started again in a new process, the worker clears up what the old one left and is done.
 *
 * Android 15+ lets the app's mediaProcessing services run 6 hours in 24, the song analysis included. Then WorkManager
 * stops the worker, and the save ends as failed.
 */
class SongFileWorker(context: Context, params: WorkerParameters, private val jobs: SongFileJobs) : CoroutineWorker(context, params) {
    @Suppress("unused") // WorkManager makes it by its name.
    constructor(context: Context, params: WorkerParameters) : this(context, params, SongFileWork.jobs(context))

    override suspend fun doWork(): Result {
        Executors.newSingleThreadExecutor { work -> Thread(work, "song-file") }.asCoroutineDispatcher().use { thread ->
            withContext(thread) {
                // Below the app's own threads and the player's, so the sound does not stutter; the user waits for this
                // one, so it is above the library analysis.
                Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT + 4 * Process.THREAD_PRIORITY_LESS_FAVORABLE)
                jobs.runWaiting { isStopped }
            }
        }
        return Result.success()
    }
}

/** The one [SongFileJobs] of the process. */
object SongFileWork {
    private const val TAG = "SongFileWork"
    private const val WORK_NAME = "song-file"
    private var shared: SongFileJobs? = null

    /** Two clean-ups at once could tell the user twice about the same file. */
    private val cleanupLock = Any()

    @Synchronized
    fun jobs(context: Context): SongFileJobs = shared ?: create(context.applicationContext).also { shared = it }

    /** The name of a file whose save was cut off by the app's end, once; its half file is deleted. Blocking. */
    fun takeInterrupted(context: Context): String? = synchronized(cleanupLock) { cleanup(context.applicationContext).takeInterrupted() }

    private fun cleanup(context: Context) =
        SongFileCleanup(UnfinishedSongFiles(context), SongFileTargets(context.contentResolver, context.packageName)::of)

    private fun create(context: Context): SongFileJobs {
        val maker = SongFileMaker.create(context)
        return SongFileJobs(
            // Appended: a worker that is just ending would miss a save started now.
            schedule = {
                WorkManager.getInstance(context).enqueueUniqueWork(
                    WORK_NAME,
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                    OneTimeWorkRequestBuilder<SongFileWorker>().build(),
                )
            },
            save = maker::save,
            saveAgain = { made, order, isCancelled, onProgress -> maker.saveAgain(made, order.fileName, order.treeUri, isCancelled, onProgress) },
            forget = maker::forget,
            cleanUp = { synchronized(cleanupLock) { cleanup(context).cleanUp() } },
            logFailure = { what, error -> Log.w(TAG, what, error) },
        )
    }
}
