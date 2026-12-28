package dev.musicplayer.music_player.fullbackup

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** What to back up, and the limits that the finished zip is checked with. */
class FullBackupOrder(val request: FullBackupRequest, val limits: ZipDirectoryLimits)

/**
 * Makes full backups, one at a time in the whole process and without a line: another [start] is refused while one runs.
 * The work lives only in memory. If Android ends the app's process, it is gone, and [tellOfEarlierRun] deletes what it
 * left and makes [state] say that it was cut off.
 *
 * [note] always holds what [state] says, and gets it first, so an end is told until [forgetEnd], also by a later
 * process.
 *
 * [schedule] makes someone call [runWaiting] on a background thread ([FullBackupWorker]), or tells that nobody will;
 * [save] is that of [FullBackupSave], the clean-ups are those of [FullBackupCleanup]. Thread-safe. Every function
 * waits for the disk.
 */
class FullBackupJobs(
    private val note: FullBackupStateNote,
    private val schedule: (onFailure: (Throwable) -> Unit) -> Unit,
    private val save: (FullBackupOrder, isStopped: () -> Boolean, onProgress: (FullBackupStep) -> Unit) -> FullBackupEnd,
    private val cleanUp: () -> Unit,
    private val takeInterrupted: () -> String?,
    private val logFailure: (String, Throwable?) -> Unit = { _, _ -> },
) {
    private class Job(val order: FullBackupOrder) {
        val request get() = order.request

        /** By the user. */
        @Volatile var isStopped = false
    }

    private val lock = Any()

    // All changed with [lock].
    private var waiting: Job? = null
    private var running: Job? = null
    private var isNoteRead = false

    /** The backup that an earlier process did not end, until [tellOfEarlierRun] knows what became of it. */
    private var unended: FullBackupState.Running? = null

    /** The app's start and a worker that WorkManager starts again can come at the same moment. */
    private val lookingBack = Any()

    private val mutableState = MutableStateFlow<FullBackupState?>(null)

    /** Null before the first backup and after [forgetEnd]. An end stays here until then, also without a screen. */
    val state: StateFlow<FullBackupState?> = mutableState.asStateFlow()

    /** Makes [state] the end that an earlier process noted, if nobody has seen it. Quick; only the first call does anything. */
    fun readNotedEnd() = synchronized(lock) {
        if (isNoteRead) return@synchronized
        isNoteRead = true
        when (val noted = note.read()) {
            is FullBackupState.Running -> unended = noted
            is FullBackupState.Ended -> mutableState.value = noted
            null -> Unit
        }
    }

    /** False, and nothing of [order] is touched, while another backup runs. An end that nobody has seen is forgotten. */
    fun start(order: FullBackupOrder): Boolean {
        synchronized(lock) {
            readNotedEnd()
            if (mutableState.value is FullBackupState.Running) return false
            unended = null
            waiting = Job(order)
            val request = order.request
            show(FullBackupState.Running(request.treeUri, songsDone = 0, request.songs.count { !it.isMissing }, percent = 0, isWriting = false))
        }
        schedule(::notScheduled)
        return true
    }

    /** Nobody will work on the waiting backup. */
    private fun notScheduled(error: Throwable) = synchronized(lock) {
        logFailure("The full backup was not scheduled", error)
        endWaiting(FullBackupEnd.Failed(error.toString()))
    }

    /**
     * For the user. A backup that waits for its worker is stopped at once, one at work a moment later; one that has its
     * name already still ends as saved. Nothing happens without a backup.
     */
    fun stop() = synchronized(lock) {
        running?.isStopped = true
        endWaiting(FullBackupEnd.Stopped)
    }

    private fun endWaiting(end: FullBackupEnd) {
        val job = waiting ?: return
        waiting = null
        job.request.smallZip.delete()
        show(FullBackupState.Ended(job.request.treeUri, end))
    }

    /** The user has seen how the backup ended. One at work goes on. */
    fun forgetEnd() = synchronized(lock) {
        readNotedEnd()
        if (mutableState.value is FullBackupState.Ended) show(null)
    }

    /**
     * Works on the waiting backup. Without one it only looks back: a worker that WorkManager starts again in a new
     * process finds none. [isStopped]: Android wants the work to end; the backup then was cut off.
     */
    fun runWaiting(isStopped: () -> Boolean) {
        // Not begun yet: WorkManager starts the worker again, and the backup waits for that.
        if (isStopped()) return
        val job = synchronized(lock) {
            if (running != null) return
            waiting?.also {
                waiting = null
                running = it
            }
        } ?: return tellOfEarlierRun()
        val end = run(job, isStopped)
        synchronized(lock) {
            running = null
            show(FullBackupState.Ended(job.request.treeUri, end))
        }
    }

    private fun run(job: Job, isStopped: () -> Boolean): FullBackupEnd {
        val request = job.request
        // Made at the first step, which knows how many songs there are after all.
        var steps: FullBackupProgress? = null
        fun report(step: FullBackupStep) {
            val thinned = steps ?: FullBackupProgress(step.songCount, step.songBytes) { songsDone, percent ->
                step(FullBackupState.Running(request.treeUri, songsDone, step.songCount, percent, isWriting = true))
            }.also { steps = it }
            thinned.report(step.songsDone, step.copiedBytes)
        }
        val end = try {
            save(job.order, { job.isStopped || isStopped() }, ::report)
        } catch (e: Throwable) {
            // Out of memory, for example. Without an end no other backup could be made.
            logFailure("The full backup broke off", e)
            FullBackupEnd.Failed(e.toString())
        } finally {
            request.smallZip.delete()
        }
        if (end is FullBackupEnd.Failed) logFailure("The full backup failed: ${end.reason}", null)
        // The user did not ask for it when only Android stopped the work.
        return if (end == FullBackupEnd.Stopped && !job.isStopped) FullBackupEnd.CutOff(fileName = null) else end
    }

    /** Only the first step goes on the disk: after it a cut-off backup has a note of its own ([FullBackupNotes]). */
    private fun step(state: FullBackupState.Running) = synchronized(lock) {
        val isFirst = (mutableState.value as? FullBackupState.Running)?.isWriting != true
        if (isFirst) show(state) else mutableState.value = state
    }

    /**
     * For the app's start: deletes what earlier runs of the app left behind, and tells of a backup that one of them did
     * not end, once. Can take long, as the folder may be one of a cloud app.
     */
    fun tellOfEarlierRun(): Unit = synchronized(lookingBack) {
        readNotedEnd()
        val isNews = mutableState.value == null
        val fileName = try {
            // With something else to tell, a cut-off backup keeps its note and is told at a later start.
            if (isNews) takeInterrupted() else null.also { cleanUp() }
        } catch (e: RuntimeException) {
            logFailure("Old full backups were not cleaned up", e)
            null
        }
        if (isNews) tellCutOff(fileName)
    }

    private fun tellCutOff(fileName: String?) = synchronized(lock) {
        val earlier = unended
        unended = null
        // A new backup was started meanwhile: the old one is no news any more.
        if (mutableState.value != null) return@synchronized
        when {
            // Without a name it was cut off before it began to write. Once it writes, no name means that it got its own
            // name just before the end (it is in the folder), or that the folder can't be reached now: told later.
            fileName != null || earlier?.isWriting == false ->
                show(FullBackupState.Ended(earlier?.treeUri, FullBackupEnd.CutOff(fileName)))
            earlier != null -> note.write(null)
        }
    }

    /** With [lock], so that the disk gets the states in the same order. */
    private fun show(state: FullBackupState?) {
        note.write(state)
        mutableState.value = state
    }
}
