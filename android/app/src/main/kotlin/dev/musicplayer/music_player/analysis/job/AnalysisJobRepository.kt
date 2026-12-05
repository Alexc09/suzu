package dev.musicplayer.music_player.analysis.job

import android.content.Context
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.io.File

/** Saves the job state; the real one uses SharedPreferences, tests keep it in memory. */
interface AnalysisJobStorage {
    fun load(): AnalysisJobState
    fun save(state: AnalysisJobState)

    /** The charging rule the scheduled work was given; null when none is scheduled. */
    var scheduledWithCharging: Boolean?
}

/**
 * The job's state and its analysed songs, shared by the worker (created by WorkManager) and the
 * Flutter bridge in the same process. Every change goes through [update], one at a time.
 */
class AnalysisJobRepository(private val storage: AnalysisJobStorage, val inbox: AnalysisInbox) {
    private val mutableState = MutableStateFlow(storage.load())
    private val mutableWaitingResults = MutableStateFlow(inbox.ids().size)

    val state: StateFlow<AnalysisJobState> = mutableState.asStateFlow()

    /** Analysed songs not yet taken by Flutter. */
    val waitingResultCount: StateFlow<Int> = mutableWaitingResults.asStateFlow()

    var scheduledWithCharging: Boolean?
        @Synchronized get() = storage.scheduledWithCharging
        @Synchronized set(value) {
            storage.scheduledWithCharging = value
        }

    @Synchronized
    fun update(transform: (AnalysisJobState) -> AnalysisJobState): AnalysisJobState {
        val next = transform(mutableState.value)
        if (next != mutableState.value) {
            storage.save(next)
            mutableState.value = next
        }
        return next
    }

    /** Saves one analysed song and marks it finished. */
    @Synchronized
    fun saveResult(mediaStoreId: Long, encoded: ByteArray) {
        inbox.write(mediaStoreId, encoded)
        mutableWaitingResults.value = inbox.ids().size
        update { AnalysisJobPlan.finished(it, mediaStoreId, hasFailed = false) }
    }

    @Synchronized
    fun confirmResults(mediaStoreIds: List<Long>) {
        inbox.delete(mediaStoreIds)
        mutableWaitingResults.value = inbox.ids().size
    }

    companion object {
        private const val INBOX_FOLDER = "analysis-results"

        @Volatile
        private var shared: AnalysisJobRepository? = null

        /**
         * The one repository of this process. A process-wide instance is needed because
         * WorkManager creates the worker itself; tests build their own with in-memory storage.
         */
        fun get(context: Context): AnalysisJobRepository =
            shared ?: synchronized(this) {
                shared ?: AnalysisJobRepository(
                    PrefsAnalysisJobStorage(context.applicationContext),
                    AnalysisInbox(File(context.applicationContext.noBackupFilesDir, INBOX_FOLDER)),
                ).also { shared = it }
            }
    }
}
