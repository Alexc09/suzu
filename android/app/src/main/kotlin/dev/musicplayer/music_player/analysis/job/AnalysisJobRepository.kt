package dev.musicplayer.music_player.analysis.job

import android.content.Context
import android.util.Log
import dev.musicplayer.music_player.library.MediaStoreScanner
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

    /** The song being analysed; null when none is. Still there after the app died on it. */
    var songAtWork: SongAtWork?
}

/** Analysed songs waiting for Flutter: full analyses and fill-ins. */
data class WaitingResults(val fullCount: Int, val fillInCount: Int) {
    val totalCount get() = fullCount + fillInCount
}

/**
 * The job's state and its analysed songs, shared by the worker (created by WorkManager) and the
 * Flutter bridge in the same process. Every change goes through [update], one at a time.
 */
class AnalysisJobRepository(
    private val storage: AnalysisJobStorage,
    /** Full analyses waiting for Flutter. */
    val inbox: AnalysisInbox,
    /** Fill-ins (language, BPM/key or the length of songs that have their tags) waiting for Flutter. */
    val fillInInbox: AnalysisInbox,
    /** This app build (its install or update time): failures of other builds are tried again. */
    appBuild: Long,
    /** Song lengths for the time left. */
    songLengths: SongLengthSource = SongLengthSource { null },
) {
    private val waitingMusic = WaitingMusic(songLengths)

    private val mutableState = MutableStateFlow(
        storage.load().let { loaded ->
            AnalysisJobPlan.allowRetriesAtStart(AnalysisJobPlan.forgetFailuresOfOtherBuilds(loaded, appBuild))
                .also { if (it != loaded) storage.save(it) }
        },
    )
    private val mutableWaiting = MutableStateFlow(waitingCounts())

    val state: StateFlow<AnalysisJobState> = mutableState.asStateFlow()

    /** Analysed songs not yet taken by Flutter: full analyses and fill-ins. */
    val waiting: StateFlow<WaitingResults> = mutableWaiting.asStateFlow()

    /** See [WaitingMusic.leftMs]: call it off the main thread. */
    fun musicLeftMs(state: AnalysisJobState): Long? = waitingMusic.leftMs(state)

    /** Every song with a result waiting, in either inbox. */
    fun waitingIds(): Set<Long> = inbox.ids() + fillInInbox.ids()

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

    /** Notes on disk that [song] is being analysed; null: no longer. */
    @Synchronized
    fun setSongAtWork(song: SongAtWork?) {
        storage.songAtWork = song
    }

    /**
     * Counts it when an earlier process died on a song ([AnalysisJobPlan.diedOn]). Returns that song and the end,
     * for the log. Only for the worker, while it analyses nothing.
     */
    @Synchronized
    fun countDeathOnSong(ends: ProcessEnds): Pair<Long, ProcessEnd>? {
        val song = storage.songAtWork ?: return null
        val end = ends.endOf(song.pid, song.startedAtMs)
        update { AnalysisJobPlan.diedOn(it, song.songId, end) }
        storage.songAtWork = null
        return song.songId to end
    }

    /**
     * The running worker found nothing to do and ends, which takes it a moment (it frees the models): songs added
     * from now on need another worker.
     */
    @get:Synchronized
    var isWorkerEnding = false
        private set

    @Synchronized
    fun onWorkerStarted() {
        isWorkerEnding = false
    }

    /** The song the worker of this process took last. */
    private var takenSong: Long? = null

    /** It was taken for the parts it missed only, whatever became of the queue since. */
    private var isTakenForFillIn = false

    /**
     * What comes out of [takenSong] is not wanted any more: its file changed since the worker took it, or a full
     * analysis is wanted and it was taken for a fill-in.
     */
    private var isTakenSongOutdated = false

    /** The state when it has a next song. Null ends the worker ([isWorkerEnding]); no song can slip in between. */
    @Synchronized
    fun stateWithNextOrEnd(): AnalysisJobState? {
        val state = mutableState.value
        val next = AnalysisJobPlan.next(state)
        isWorkerEnding = next == null
        takenSong = next
        isTakenForFillIn = next in state.fillIn
        isTakenSongOutdated = false
        return if (isWorkerEnding) null else state
    }

    private fun isOutdated(mediaStoreId: Long) = isTakenSongOutdated && mediaStoreId == takenSong

    /** See [AnalysisJobPlan.addAgain]. */
    @Synchronized
    fun startAgain(mediaStoreIds: List<Long>, onlyWhileCharging: Boolean) {
        if (takenSong in mediaStoreIds && isTakenForFillIn) isTakenSongOutdated = true
        update { AnalysisJobPlan.addAgain(it, mediaStoreIds, onlyWhileCharging) }
    }

    /** See [AnalysisJobPlan.songFilesChanged]; also drops results of the old files when the sound is another one. */
    @Synchronized
    fun songFilesChanged(mediaStoreIds: List<Long>, isSoundSame: Boolean) {
        if (takenSong in mediaStoreIds) isTakenSongOutdated = true
        // The note of a process that died on the old file.
        storage.songAtWork?.songId?.let { if (it in mediaStoreIds && it != takenSong) storage.songAtWork = null }
        if (!isSoundSame) confirmResults(mediaStoreIds)
        update { AnalysisJobPlan.songFilesChanged(it, mediaStoreIds, isSoundSame) }
    }

    /**
     * The song could not be analysed ([AnalysisJobPlan.finished]). False when it is outdated ([isTakenSongOutdated]): then it
     * says nothing about the song, which stays in the queue if it is there.
     */
    @Synchronized
    fun markFailed(mediaStoreId: Long, isRetriedAtStart: Boolean): Boolean {
        if (isOutdated(mediaStoreId)) return false
        update { AnalysisJobPlan.finished(it, mediaStoreId, hasFailed = true, isRetriedAtStart = isRetriedAtStart) }
        return true
    }

    /**
     * Saves one analysed song (a full analysis or a fill-in) and marks it finished. [failedParts]
     * ([SongPart][dev.musicplayer.music_player.analysis.SongPart] mask): parts that failed or came
     * out empty; they are left out of [encoded] and not tried again in this app build. [measured]: what
     * the song says about this phone's speed, if anything. [alsoSave] keeps what else goes with it.
     *
     * False, and nothing saved, when the result is outdated ([isTakenSongOutdated]). Throws an IOException when the result can't be
     * written; the song then stays in the queue.
     */
    @Synchronized
    fun saveResult(
        mediaStoreId: Long,
        encoded: ByteArray,
        isFillIn: Boolean,
        failedParts: Int = 0,
        measured: MeasuredSong? = null,
        alsoSave: () -> Unit = {},
    ): Boolean {
        if (isOutdated(mediaStoreId)) return false
        (if (isFillIn) fillInInbox else inbox).write(mediaStoreId, encoded)
        alsoSave()
        mutableWaiting.value = waitingCounts()
        update { state ->
            val finished = AnalysisJobPlan.finished(state, mediaStoreId, hasFailed = false, failedParts = failedParts)
            if (measured == null) finished else finished.copy(speeds = finished.speeds.with(measured))
        }
        return true
    }

    @Synchronized
    fun confirmResults(mediaStoreIds: List<Long>) {
        inbox.delete(mediaStoreIds)
        fillInInbox.delete(mediaStoreIds)
        mutableWaiting.value = waitingCounts()
    }

    private fun waitingCounts() = WaitingResults(inbox.ids().size, fillInInbox.ids().size)

    companion object {
        /**
         * When this build was installed or updated. The version code alone would not change for
         * builds that keep the same version number (every development install does).
         */
        private fun appBuild(context: Context): Long =
            context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime

        private fun readSongLengths(context: Context): Map<Long, Long>? =
            try {
                MediaStoreScanner(context.contentResolver).songLengthsMs()
            } catch (e: SecurityException) {
                Log.w(TAG, "No time left: the song lengths can't be read", e)
                null
            } catch (e: IllegalStateException) {
                Log.w(TAG, "No time left: the song lengths can't be read", e)
                null
            }

        private const val TAG = "AnalysisJobRepository"
        private const val INBOX_FOLDER = "analysis-results"
        private const val FILL_IN_INBOX_FOLDER = "analysis-fill-ins"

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
                    AnalysisInbox(File(context.applicationContext.noBackupFilesDir, FILL_IN_INBOX_FOLDER)),
                    appBuild(context.applicationContext),
                    { readSongLengths(context.applicationContext) },
                ).also { shared = it }
            }
    }
}
