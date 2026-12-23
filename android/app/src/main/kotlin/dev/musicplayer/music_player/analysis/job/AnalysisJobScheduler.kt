package dev.musicplayer.music_player.analysis.job

import android.content.Context
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkRequest
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import java.util.concurrent.TimeUnit

/**
 * Keeps WorkManager's unique work in step with the job state. WorkManager keeps the work across
 * app restarts and reboots and starts it when its constraint (charging) is met.
 */
class AnalysisJobScheduler(context: Context, private val repository: AnalysisJobRepository) {
    private val workManager = WorkManager.getInstance(context.applicationContext)

    /** Schedules, keeps or cancels the work to match the current state. One call at a time, so the newest state wins. */
    @Synchronized
    fun apply() {
        when (val schedule = AnalysisJobPlan.schedule(repository.state.value)) {
            AnalysisSchedule.None -> {
                workManager.cancelUniqueWork(WORK_NAME)
                repository.scheduledWithCharging = null
            }
            is AnalysisSchedule.Run -> {
                val policy = AnalysisJobPlan.enqueuePolicy(
                    repository.scheduledWithCharging,
                    schedule,
                    scheduledWork(),
                    repository.isWorkerEnding,
                )
                val request = OneTimeWorkRequestBuilder<AnalysisWorker>()
                    .setConstraints(Constraints.Builder().setRequiresCharging(schedule.requiresCharging).build())
                    // Android stops long background runs often; each stop adds to the backoff. The
                    // default (30 s doubling, up to 5 hours) would leave the job idle for hours.
                    .setBackoffCriteria(BackoffPolicy.LINEAR, WorkRequest.MIN_BACKOFF_MILLIS, TimeUnit.MILLISECONDS)
                    .build()
                workManager.enqueueUniqueWork(
                    WORK_NAME,
                    when (policy) {
                        EnqueuePolicy.KEEP -> ExistingWorkPolicy.KEEP
                        EnqueuePolicy.REPLACE -> ExistingWorkPolicy.REPLACE
                        EnqueuePolicy.APPEND -> ExistingWorkPolicy.APPEND_OR_REPLACE
                    },
                    request,
                )
                repository.scheduledWithCharging = schedule.requiresCharging
            }
        }
    }

    /** The unfinished work WorkManager holds, or null. Blocks briefly: call it off the main thread. */
    private fun scheduledWork(): ScheduledWork? =
        workManager.getWorkInfosForUniqueWork(WORK_NAME).get()
            .firstOrNull { !it.state.isFinished }
            ?.let { ScheduledWork(isRunning = it.state == WorkInfo.State.RUNNING, startCount = it.runAttemptCount) }

    /** True while WorkManager runs the worker (its constraints are met). */
    fun isRunning(): Flow<Boolean> =
        workManager.getWorkInfosForUniqueWorkFlow(WORK_NAME).map { infos -> infos.any { it.state == WorkInfo.State.RUNNING } }

    /** True while WorkManager holds the worker, running or waiting for its turn. */
    fun isScheduled(): Flow<Boolean> =
        workManager.getWorkInfosForUniqueWorkFlow(WORK_NAME).map { infos -> infos.any { !it.state.isFinished } }

    companion object {
        const val WORK_NAME = "song-analysis"
    }
}
