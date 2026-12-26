package dev.musicplayer.music_player.analysis.chords.library

import android.content.Context
import android.util.Log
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
import dev.musicplayer.music_player.system.failure
import dev.musicplayer.music_player.system.onFailure
import dev.musicplayer.music_player.system.workInfosOf
import java.util.concurrent.ExecutionException
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

/** Keeps WorkManager's unique work in step with the run, by the rules of the song analysis (AnalysisJobScheduler). */
class LibraryChordsScheduler(context: Context, private val repository: LibraryChordsRepository) {
    private val workManager = WorkManager.getInstance(context.applicationContext)

    /**
     * One call at a time, so the newest state wins. Returns why the work could not be scheduled (the storage is full),
     * or null. Blocks briefly: call it off the main thread.
     */
    @Synchronized
    fun apply(): Throwable? {
        when (val schedule = LibraryChordsPlan.schedule(repository.state.value)) {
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
                val enqueued = workManager.enqueueUniqueWork(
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

    private fun scheduledWork(): ScheduledWork? =
        workManager.getWorkInfosForUniqueWork(WORK_NAME).get()
            .firstOrNull { !it.state.isFinished }
            ?.let { ScheduledWork(isRunning = it.state == WorkInfo.State.RUNNING, startCount = it.runAttemptCount) }

    /** True while WorkManager runs the worker (its constraints are met). */
    fun isRunning(): Flow<Boolean> =
        workManager.workInfosOf(WORK_NAME).map { infos -> infos.any { it.state == WorkInfo.State.RUNNING } }

    companion object {
        private const val TAG = "LibraryChordsScheduler"
        const val WORK_NAME = "library-chords"
    }
}
