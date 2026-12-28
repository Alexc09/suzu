package dev.musicplayer.music_player.fullbackup

import android.content.Context
import android.os.Process
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import dev.musicplayer.music_player.songfile.PickedFolderSongFileTarget
import dev.musicplayer.music_player.system.onFailure
import java.util.concurrent.Executors
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * Runs [FullBackupJobs], so a backup goes on while the app is in the background or swiped away. The backup is only in
 * memory: started again in a new process, the worker cleans up what the old one left and is done.
 *
 * Android 15+ lets the app's dataSync services run 6 hours in 24. Then WorkManager stops the worker, and the backup was
 * cut off. If Android refuses the foreground service (the app is in the background), the backup runs as ordinary work,
 * which may take about 10 minutes. The notification goes when the worker ends.
 */
class FullBackupWorker(context: Context, params: WorkerParameters, private val jobs: FullBackupJobs) : CoroutineWorker(context, params) {
    @Suppress("unused") // WorkManager makes it by its name.
    constructor(context: Context, params: WorkerParameters) : this(context, params, FullBackupWork.jobs(context))

    override suspend fun doWork(): Result = coroutineScope {
        val notifying = launch { notify(FullBackupNotification(applicationContext)) }
        runBackup()
        notifying.cancel()
        Result.success()
    }

    private suspend fun notify(notification: FullBackupNotification): Unit = coroutineScope {
        launch { notification.keepRight(this@FullBackupWorker) }
        var wasPromoted: Boolean? = null
        FullBackupNotification.showEach(jobs.state) { look ->
            val isPromoted = notification.tryPromote(this@FullBackupWorker, look)
            if (isPromoted != wasPromoted) {
                Log.i(TAG, if (isPromoted) "Runs as a foreground service" else "Runs without a foreground service: ${notification.lastRefusal}")
                wasPromoted = isPromoted
            }
        }
    }

    private suspend fun runBackup() {
        Executors.newSingleThreadExecutor { work -> Thread(work, "full-backup") }.asCoroutineDispatcher().use { thread ->
            withContext(thread) {
                // Below the app's own threads and the player's, so the sound does not stutter.
                Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT + 4 * Process.THREAD_PRIORITY_LESS_FAVORABLE)
                jobs.runWaiting { isStopped }
            }
        }
    }

    private companion object {
        const val TAG = "FullBackupWorker"
    }
}

/** The one [FullBackupJobs] of the process. */
object FullBackupWork {
    private const val TAG = "FullBackupWork"
    private const val WORK_NAME = "full-backup"
    private var shared: FullBackupJobs? = null

    @Synchronized
    fun jobs(context: Context): FullBackupJobs = shared ?: create(context.applicationContext).also { shared = it }

    /** For the notification's button. Without a backup in this process there is nothing to stop. */
    fun stop() {
        synchronized(this) { shared }?.stop()
    }

    private fun create(context: Context): FullBackupJobs {
        val cleanup = FullBackupCleanup(FullBackupNotes(context)) { PickedFolderSongFileTarget(context.contentResolver, it) }
        return FullBackupJobs(
            note = FullBackupStateNote(context),
            // Appended: a worker that is just ending would miss a backup started now.
            schedule = { onFailure ->
                WorkManager.getInstance(context).enqueueUniqueWork(
                    WORK_NAME,
                    ExistingWorkPolicy.APPEND_OR_REPLACE,
                    OneTimeWorkRequestBuilder<FullBackupWorker>().build(),
                ).onFailure(onFailure)
            },
            save = { order, isStopped, onProgress -> FullBackupSave(context, order.limits).save(order.request, isStopped, onProgress) },
            cleanUp = cleanup::cleanUp,
            takeInterrupted = cleanup::takeInterrupted,
            logFailure = { what, error -> Log.w(TAG, what, error) },
        )
    }
}
