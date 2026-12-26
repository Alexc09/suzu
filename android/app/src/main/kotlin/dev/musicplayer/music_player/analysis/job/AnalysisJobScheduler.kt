package dev.musicplayer.music_player.analysis.job

import android.content.Context
import android.util.Log
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkRequest
import dev.musicplayer.music_player.system.failure
import dev.musicplayer.music_player.system.onFailure
import dev.musicplayer.music_player.system.workInfosOf
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import java.util.concurrent.ExecutionException
import java.util.concurrent.TimeUnit

/**
 * Keeps WorkManager's unique work in step with the job state. WorkManager keeps the work across
 * app restarts and reboots and starts it when its constraint (charging) is met.
 */
class AnalysisJobScheduler(context: Context, private val repository: AnalysisJobRepository) {
    private val workManager = WorkManager.getInstance(context.applicationContext)

    /**
     * Schedules, keeps or cancels the work to match the current state. One call at a time, so the newest state wins.
     * Returns why the work could not be scheduled (the storage is full), or null. Blocks briefly: call it off the main thread.
     */
    @Synchronized
    fun apply(): Throwable? {
        when (val schedule = AnalysisJobPlan.schedule(repository.state.value)) {
            AnalysisSchedule.None -> {
                // The worker, should it run all the same, finds nothing to do.
                workManager.cancelUniqueWork(WORK_NAME).onFailure { Log.w(TAG, "The work was not cancelled", it) }
                repository.scheduledWithCharging = null
                return null
            }
            is AnalysisSchedule.Run -> {
                val scheduled = try {
                    scheduledWork()
                } catch (e: ExecutionException) {
                    return notScheduled(e.cause ?: e)
                }
                val policy = AnalysisJobPlan.enqueuePolicy(
                    repository.scheduledWithCharging,
                    schedule,
                    scheduled,
                    repository.isWorkerEnding,
                )
                val request = OneTimeWorkRequestBuilder<AnalysisWorker>()
                    .setConstraints(Constraints.Builder().setRequiresCharging(schedule.requiresCharging).build())
                    // Android stops long background runs often; each stop adds to the backoff. The
                    // default (30 s doubling, up to 5 hours) would leave the job idle for hours.
                    .setBackoffCriteria(BackoffPolicy.LINEAR, WorkRequest.MIN_BACKOFF_MILLIS, TimeUnit.MILLISECONDS)
                    .build()
                val enqueued = workManager.enqueueUniqueWork(
                    WORK_NAME,
                    when (policy) {
                        EnqueuePolicy.KEEP -> ExistingWorkPolicy.KEEP
                        EnqueuePolicy.REPLACE -> ExistingWorkPolicy.REPLACE
                        EnqueuePolicy.APPEND -> ExistingWorkPolicy.APPEND_OR_REPLACE
                    },
                    request,
                )
                enqueued.failure()?.let { return notScheduled(it) }
                repository.scheduledWithCharging = schedule.requiresCharging
                return null
            }
        }
    }

    private fun notScheduled(error: Throwable): Throwable {
        Log.w(TAG, "The work was not scheduled", error)
        return error
    }

    /** The unfinished work WorkManager holds, or null. Blocks briefly: call it off the main thread. */
    private fun scheduledWork(): ScheduledWork? =
        workManager.getWorkInfosForUniqueWork(WORK_NAME).get()
            .firstOrNull { !it.state.isFinished }
            ?.let { ScheduledWork(isRunning = it.state == WorkInfo.State.RUNNING, startCount = it.runAttemptCount) }

    /** True while WorkManager runs the worker (its constraints are met). */
    fun isRunning(): Flow<Boolean> =
        workManager.workInfosOf(WORK_NAME).map { infos -> infos.any { it.state == WorkInfo.State.RUNNING } }

    /** True while WorkManager holds the worker, running or waiting for its turn. */
    fun isScheduled(): Flow<Boolean> =
        workManager.workInfosOf(WORK_NAME).map { infos -> infos.any { !it.state.isFinished } }

    companion object {
        private const val TAG = "AnalysisJobScheduler"
        const val WORK_NAME = "song-analysis"
    }
}
