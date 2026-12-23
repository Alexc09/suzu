package dev.musicplayer.music_player.analysis.chords.library

import android.content.Context
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkInfo
import androidx.work.WorkManager
import androidx.work.WorkRequest
import dev.musicplayer.music_player.analysis.job.AnalysisJobPlan
import dev.musicplayer.music_player.analysis.job.AnalysisSchedule
import dev.musicplayer.music_player.analysis.job.EnqueuePolicy
import dev.musicplayer.music_player.analysis.job.ScheduledWork
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

/** Keeps WorkManager's unique work in step with the run, by the rules of the song analysis (AnalysisJobScheduler). */
class LibraryChordsScheduler(context: Context, private val repository: LibraryChordsRepository) {
    private val workManager = WorkManager.getInstance(context.applicationContext)

    /** One call at a time, so the newest state wins. Blocks briefly: call it off the main thread. */
    @Synchronized
    fun apply() {
        when (val schedule = LibraryChordsPlan.schedule(repository.state.value)) {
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
                workManager.enqueueUniqueWork(
                    WORK_NAME,
                    when (policy) {
                        EnqueuePolicy.KEEP -> ExistingWorkPolicy.KEEP
                        EnqueuePolicy.REPLACE -> ExistingWorkPolicy.REPLACE
                        EnqueuePolicy.APPEND -> ExistingWorkPolicy.APPEND_OR_REPLACE
                    },
                    OneTimeWorkRequestBuilder<LibraryChordsWorker>()
                        .setConstraints(Constraints.Builder().setRequiresCharging(schedule.requiresCharging).build())
                        // As for the song analysis: Android's default would wait up to 5 hours after some stops.
                        .setBackoffCriteria(BackoffPolicy.LINEAR, WorkRequest.MIN_BACKOFF_MILLIS, TimeUnit.MILLISECONDS)
                        .build(),
                )
                repository.scheduledWithCharging = schedule.requiresCharging
            }
        }
    }

    private fun scheduledWork(): ScheduledWork? =
        workManager.getWorkInfosForUniqueWork(WORK_NAME).get()
            .firstOrNull { !it.state.isFinished }
            ?.let { ScheduledWork(isRunning = it.state == WorkInfo.State.RUNNING, startCount = it.runAttemptCount) }

    /** True while WorkManager runs the worker (its constraints are met). */
    fun isRunning(): Flow<Boolean> =
        workManager.getWorkInfosForUniqueWorkFlow(WORK_NAME).map { infos -> infos.any { it.state == WorkInfo.State.RUNNING } }

    companion object {
        const val WORK_NAME = "library-chords"
    }
}
