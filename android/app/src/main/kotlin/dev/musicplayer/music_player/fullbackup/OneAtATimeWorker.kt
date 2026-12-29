package dev.musicplayer.music_player.fullbackup

import android.content.Context
import android.os.Process
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import java.util.concurrent.Executors
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * Runs [OneAtATimeJobs], so a job goes on while the app is in the background or swiped away. The job is only in memory:
 * started again in a new process, the worker cleans up what the old one left and is done.
 *
 * Android 15+ lets the app's dataSync services run 6 hours in 24. Then WorkManager stops the worker, and the job was
 * cut off. If Android refuses the foreground service (the app is in the background), the job runs as ordinary work,
 * which may take about 10 minutes. The notification goes when the worker ends.
 */
abstract class OneAtATimeWorker(context: Context, params: WorkerParameters, private val jobs: OneAtATimeJobs<*, *>) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result = coroutineScope {
        val notifying = launch { notify(FullBackupNotification(applicationContext)) }
        runJob()
        notifying.cancel()
        Result.success()
    }

    private suspend fun notify(notification: FullBackupNotification): Unit = coroutineScope {
        launch { notification.keepRight(this@OneAtATimeWorker) }
        var wasPromoted: Boolean? = null
        FullBackupNotification.showEach(jobs.state) { look ->
            val isPromoted = notification.tryPromote(this@OneAtATimeWorker, look)
            if (isPromoted != wasPromoted) {
                Log.i(TAG, if (isPromoted) "Runs as a foreground service" else "Runs without a foreground service: ${notification.lastRefusal}")
                wasPromoted = isPromoted
            }
        }
    }

    private suspend fun runJob() {
        Executors.newSingleThreadExecutor { work -> Thread(work, "full-backup") }.asCoroutineDispatcher().use { thread ->
            withContext(thread) {
                // Below the app's own threads and the player's, so the sound does not stutter.
                Process.setThreadPriority(Process.THREAD_PRIORITY_DEFAULT + 4 * Process.THREAD_PRIORITY_LESS_FAVORABLE)
                jobs.runWaiting { isStopped }
            }
        }
    }

    private companion object {
        const val TAG = "OneAtATimeWorker"
    }
}

class FullBackupWorker(context: Context, params: WorkerParameters, jobs: FullBackupJobs) : OneAtATimeWorker(context, params, jobs) {
    @Suppress("unused") // WorkManager makes it by its name.
    constructor(context: Context, params: WorkerParameters) : this(context, params, FullBackupWork.jobs(context))
}

class SongRestoreWorker(context: Context, params: WorkerParameters, jobs: SongRestoreJobs) : OneAtATimeWorker(context, params, jobs) {
    @Suppress("unused") // WorkManager makes it by its name.
    constructor(context: Context, params: WorkerParameters) : this(context, params, FullBackupWork.restoreJobs(context))
}
