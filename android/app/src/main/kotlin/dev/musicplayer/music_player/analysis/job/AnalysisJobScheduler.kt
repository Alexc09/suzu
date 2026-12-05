package dev.musicplayer.music_player.analysis.job

import android.content.Context
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkInfo
import androidx.work.WorkManager
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

/**
 * Keeps WorkManager's unique work in step with the job state. WorkManager keeps the work across
 * app restarts and reboots and starts it when its constraint (charging) is met.
 */
class AnalysisJobScheduler(context: Context, private val repository: AnalysisJobRepository) {
    private val workManager = WorkManager.getInstance(context.applicationContext)

    /** Schedules, keeps or cancels the work to match the current state. */
    fun apply() {
        when (val schedule = AnalysisJobPlan.schedule(repository.state.value)) {
            AnalysisSchedule.None -> {
                workManager.cancelUniqueWork(WORK_NAME)
                repository.scheduledWithCharging = null
            }
            is AnalysisSchedule.Run -> {
                val policy = AnalysisJobPlan.enqueuePolicy(repository.scheduledWithCharging, schedule)
                val request = OneTimeWorkRequestBuilder<AnalysisWorker>()
                    .setConstraints(Constraints.Builder().setRequiresCharging(schedule.requiresCharging).build())
                    .build()
                workManager.enqueueUniqueWork(
                    WORK_NAME,
                    when (policy) {
                        EnqueuePolicy.KEEP -> ExistingWorkPolicy.KEEP
                        EnqueuePolicy.REPLACE -> ExistingWorkPolicy.REPLACE
                    },
                    request,
                )
                repository.scheduledWithCharging = schedule.requiresCharging
            }
        }
    }

    /** True while WorkManager runs the worker (its constraints are met). */
    fun isRunning(): Flow<Boolean> =
        workManager.getWorkInfosForUniqueWorkFlow(WORK_NAME).map { infos -> infos.any { it.state == WorkInfo.State.RUNNING } }

    companion object {
        const val WORK_NAME = "song-analysis"
    }
}
