package dev.musicplayer.music_player.songfile

import android.database.sqlite.SQLiteFullException
import android.net.Uri
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** The newest save: how far it is, or how it ended. */
sealed interface SongFileState {
    val songId: Long

    /** The song's title, to say which song is being saved. */
    val title: String

    /** The name asked for, with its ending. */
    val fileName: String

    /** The picked folder; null for Music/Suzu. */
    val treeUri: Uri?
    val withEqualizer: Boolean

    /** Also while it waits for its worker. [percent] is 0..100; null when the song does not say how long it is. */
    data class Running(
        override val songId: Long,
        override val title: String,
        override val fileName: String,
        override val treeUri: Uri?,
        override val withEqualizer: Boolean,
        val percent: Int?,
    ) : SongFileState

    data class Saved(
        override val songId: Long,
        override val title: String,
        override val fileName: String,
        override val treeUri: Uri?,
        override val withEqualizer: Boolean,
        val file: SavedSongFile,
        val missingTags: Set<SongFileTagPart>,
    ) : SongFileState

    /** [onlyCopies]: the file is finished in the app's own folder, so another try takes only moments. */
    data class Failed(
        override val songId: Long,
        override val title: String,
        override val fileName: String,
        override val treeUri: Uri?,
        override val withEqualizer: Boolean,
        val problem: SongFileProblem,
        val onlyCopies: Boolean,
    ) : SongFileState

    /** Nothing is left of the save. */
    data class Cancelled(
        override val songId: Long,
        override val title: String,
        override val fileName: String,
        override val treeUri: Uri?,
        override val withEqualizer: Boolean,
    ) : SongFileState
}

sealed interface SongFileStart {
    data object Started : SongFileStart

    /** Refused, because [running] is not done yet. */
    data class Busy(val running: SongFileState.Running) : SongFileStart
}

/**
 * Saves song files, one at a time in the whole process and without a line: another [start] is refused while one runs.
 * The save lives only in memory. If Android ends the app's process, it is gone, and [cleanUp] deletes what it left.
 * How a save ended outlives the process: [noteEnd] gets it before anybody hears of it, and null once it is old news;
 * [notedEnd] is what an earlier process noted.
 *
 * [schedule] makes someone call [runWaiting] on a background thread ([SongFileWorker]), or tells that nobody will; the
 * other functions are those of [SongFileMaker] and [SongFileCleanup]. Thread-safe.
 */
class SongFileJobs(
    private val schedule: (onFailure: (Throwable) -> Unit) -> Unit,
    private val save: (SongFileOrder, isCancelled: () -> Boolean, onProgress: (Int?) -> Unit) -> SongFileOutcome,
    private val saveAgain: (MadeSongFile, SongFileOrder, isCancelled: () -> Boolean, onProgress: (Int?) -> Unit) -> SongFileOutcome,
    private val forget: (MadeSongFile) -> Unit,
    private val cleanUp: () -> Unit,
    notedEnd: SongFileState? = null,
    private val noteEnd: (SongFileState?) -> Unit = {},
    private val logFailure: (String, Throwable) -> Unit = { _, _ -> },
) {
    /** [made]: the finished file of an earlier try, which only has to be copied. */
    private class Job(val order: SongFileOrder, val songId: Long, val title: String, val made: MadeSongFile?) {
        @Volatile var isCancelled = false
    }

    private val lock = Any()

    // All changed with [lock].
    private var waiting: Job? = null
    private var running: Job? = null

    /** The last save, if it failed: what [tryAgain] tries. Its [Job.made] is the kept copy. */
    private var failed: Job? = null

    /** Finished files that nobody will copy any more. The worker deletes them, as callers may be on the main thread. */
    private val abandoned = ArrayList<MadeSongFile>()

    private val mutableState = MutableStateFlow(notedEnd)

    /** Null before the first save and after [closed]. An end stays here until then, also without a screen. */
    val state: StateFlow<SongFileState?> = mutableState.asStateFlow()

    fun start(order: SongFileOrder, songId: Long, title: String): SongFileStart = startUnlessBusy {
        failed?.made?.let(abandoned::add)
        Job(order, songId, title, made = null)
    }

    /**
     * The failed save once more, maybe under another name (with the same ending) or in another folder. Only copies the
     * file if the last try had finished it and the song is as it was then. The sound is that of the first try. Only while [state] is
     * [SongFileState.Failed], or another save runs.
     */
    fun tryAgain(fileName: String, treeUri: Uri?): SongFileStart = startUnlessBusy {
        val last = checkNotNull(failed) { "No save has failed" }
        require(endingOf(fileName) == endingOf(last.order.fileName)) { "The file is a ${endingOf(last.order.fileName)}" }
        Job(last.order.copy(fileName = fileName, treeUri = treeUri), last.songId, last.title, last.made)
    }

    /** Whether [tryAgain] would only copy the finished file, and that file is what is asked for now. */
    fun hasFinishedFileOf(song: Uri, sound: SongFileSound, withEqualizer: Boolean, ending: String): Boolean = synchronized(lock) {
        val last = failed ?: return false
        val order = last.order
        last.made != null && order.song == song && order.sound == sound && order.withEqualizer == withEqualizer &&
            endingOf(order.fileName) == ending
    }

    private fun startUnlessBusy(newJob: () -> Job): SongFileStart {
        synchronized(lock) {
            (mutableState.value as? SongFileState.Running)?.let { return SongFileStart.Busy(it) }
            val job = newJob()
            failed = null
            waiting = job
            mutableState.value = runningState(job, percent = 0)
        }
        noteEnd(null)
        schedule(::notScheduled)
        return SongFileStart.Started
    }

    /** Nobody will work on the waiting save: it has failed. The finished file of an earlier try stays. */
    private fun notScheduled(error: Throwable) {
        val job = synchronized(lock) { waiting?.also { waiting = null } } ?: return
        logFailure("The save was not scheduled", error)
        val problem = if (error is SQLiteFullException) SongFileProblem.NO_SPACE else SongFileProblem.WRITE_FAILED
        end(job, End.Failed(problem, job.made))
    }

    /**
     * Stops the save. One that waits for its worker is cancelled at once, one at work a moment later; one whose file
     * has its name already still ends as saved. Nothing happens without a save.
     */
    fun cancel() = synchronized(lock) {
        running?.isCancelled = true
        waiting?.let { job ->
            waiting = null
            job.made?.let(abandoned::add)
            mutableState.value = cancelledState(job)
        }
        Unit
    }

    /**
     * The sheet is gone, so nobody will try again: forgets how the save ended, and the finished file if one was kept.
     * A save at work goes on. Touches the disk.
     */
    fun closed() {
        val kept = synchronized(lock) {
            if (mutableState.value is SongFileState.Running) return
            mutableState.value = null
            failed?.made.also { failed = null }
        }
        noteEnd(null)
        kept?.let(forget)
    }

    /**
     * Clears up after earlier saves, then works on the waiting one, if there is one: a worker that WorkManager starts
     * again in a new process finds none. [isStopped]: Android wants the work to end; the save then has failed.
     */
    fun runWaiting(isStopped: () -> Boolean) {
        clearUp()
        // Not begun yet: WorkManager starts the worker again, and the save waits for that.
        if (isStopped()) return
        val job = synchronized(lock) {
            if (running != null) return
            waiting?.also {
                waiting = null
                running = it
            }
        } ?: return
        end(job, run(job, isStopped))
    }

    private fun end(job: Job, end: End) {
        noteEnd(stateOf(job, end))
        synchronized(lock) {
            running = null
            if (end is End.Failed) failed = Job(job.order, job.songId, job.title, end.made)
            mutableState.value = stateOf(job, end)
        }
    }

    private fun clearUp() {
        val unwanted = synchronized(lock) { abandoned.toList().also { abandoned.clear() } }
        try {
            unwanted.forEach(forget)
            cleanUp()
        } catch (e: RuntimeException) {
            // An old half file must not stop a new save; the next clean-up tries again.
            logFailure("Old song files were not cleared up", e)
        }
    }

    private sealed interface End {
        class Saved(val outcome: SongFileOutcome.Saved) : End
        class Failed(val problem: SongFileProblem, val made: MadeSongFile?) : End
        data object Cancelled : End
    }

    private fun run(job: Job, isStopped: () -> Boolean): End {
        val isCancelled = { job.isCancelled || isStopped() }
        val onProgress = { percent: Int? -> synchronized(lock) { mutableState.value = runningState(job, percent) } }
        val outcome = try {
            if (job.made == null) save(job.order, isCancelled, onProgress) else saveAgain(job.made, job.order, isCancelled, onProgress)
        } catch (e: Throwable) {
            // Out of memory, or a sound library that does not load. Without an end no other song could be saved.
            logFailure("The song file was not saved", e)
            return End.Failed(SongFileProblem.WRITE_FAILED, made = null)
        }
        return when (outcome) {
            is SongFileOutcome.Saved -> End.Saved(outcome)
            is SongFileOutcome.Failed -> {
                logFailure("The song file was not saved: ${outcome.problem}", outcome.cause)
                End.Failed(outcome.problem, outcome.made)
            }
            // The user did not ask for it when only Android stopped the work.
            SongFileOutcome.Cancelled -> if (job.isCancelled) End.Cancelled else End.Failed(SongFileProblem.WRITE_FAILED, made = null)
        }
    }

    private fun runningState(job: Job, percent: Int?) =
        SongFileState.Running(job.songId, job.title, job.order.fileName, job.order.treeUri, job.order.withEqualizer, percent)

    private fun cancelledState(job: Job) =
        SongFileState.Cancelled(job.songId, job.title, job.order.fileName, job.order.treeUri, job.order.withEqualizer)

    private fun stateOf(job: Job, end: End): SongFileState {
        val order = job.order
        return when (end) {
            is End.Saved -> SongFileState.Saved(
                job.songId, job.title, order.fileName, order.treeUri, order.withEqualizer, end.outcome.file, end.outcome.missingTags,
            )
            is End.Failed -> SongFileState.Failed(
                job.songId, job.title, order.fileName, order.treeUri, order.withEqualizer, end.problem, onlyCopies = end.made != null,
            )
            End.Cancelled -> cancelledState(job)
        }
    }

    private fun endingOf(fileName: String) = fileName.substringAfterLast('.')
}
