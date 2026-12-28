package dev.musicplayer.music_player.fullbackup

import android.content.Context
import android.util.Log
import androidx.work.ExistingWorkPolicy
import androidx.work.ListenableWorker
import androidx.work.OneTimeWorkRequest
import androidx.work.WorkManager
import dev.musicplayer.music_player.songfile.PickedFolderSongFileTarget
import dev.musicplayer.music_player.system.onFailure

/** The jobs of the process: backups and restores with songs, only one of them all at work at a time. */
object FullBackupWork {
    private const val TAG = "FullBackupWork"
    private const val WORK_NAME = "full-backup"

    private class Shared(val backups: FullBackupJobs, val restores: SongRestoreJobs, val waiting: WaitingRestoreNote)

    private var shared: Shared? = null

    fun jobs(context: Context): FullBackupJobs = shared(context).backups

    fun restoreJobs(context: Context): SongRestoreJobs = shared(context).restores

    fun waitingRestore(context: Context): WaitingRestoreNote = shared(context).waiting

    /** For the notification's button. Without a job in this process there is nothing to stop. */
    fun stop() {
        val shared = synchronized(this) { shared } ?: return
        shared.backups.stop()
        shared.restores.stop()
    }

    /** See [OneAtATimeJobs.tellOfEarlierRun]. The restore first: a backup's folder can be slow to answer. */
    fun tellOfEarlierRun(context: Context) {
        restoreJobs(context).tellOfEarlierRun()
        jobs(context).tellOfEarlierRun()
    }

    @Synchronized
    private fun shared(context: Context): Shared = shared ?: create(context.applicationContext).also { shared = it }

    private fun create(context: Context): Shared {
        val turn = FullBackupTurn()
        val waiting = WaitingRestoreNote(context)
        return Shared(backups(context, turn), restores(context, turn, waiting), waiting)
    }

    private fun backups(context: Context, turn: FullBackupTurn): FullBackupJobs {
        val cleanup = FullBackupCleanup(FullBackupNotes(context)) { PickedFolderSongFileTarget(context.contentResolver, it) }
        return FullBackupJobs(
            note = FullBackupStateNote(context),
            schedule = { schedule(context, FullBackupWorker::class.java, it) },
            save = { order, isStopped, onProgress -> FullBackupSave(context, order.limits).save(order.request, isStopped, onProgress) },
            cleanUp = cleanup::cleanUp,
            takeInterrupted = cleanup::takeInterrupted,
            turn = turn,
            logFailure = ::log,
        )
    }

    private fun restores(context: Context, turn: FullBackupTurn, waiting: WaitingRestoreNote) = SongRestoreJobs(
        note = SongRestoreStateNote(context),
        schedule = { schedule(context, SongRestoreWorker::class.java, it) },
        restore = { order, isStopped, onProgress ->
            check(SongRestoreJobs.canRestoreSongs) { "Songs can't be restored on this Android version" }
            SongRestorer(context, order.limits).restore(order.zip, isStopped, onProgress)
        },
        waiting = waiting,
        cleanUp = { cleanUpRestores(context) },
        turn = turn,
        logFailure = ::log,
    )

    private fun cleanUpRestores(context: Context) {
        val notes = SongRestoreNotes(context)
        if (SongRestoreJobs.canRestoreSongs) {
            SongRestoreCleanup(notes, RestoredSongTarget(context.contentResolver, context.packageName)).cleanUp()
        } else {
            // A look into a backup leaves them on every version.
            notes.smallZipsOfEarlierRuns().forEach { it.delete() }
        }
    }

    /** One name for both kinds, and appended: a worker that is just ending would miss a job started now. */
    private fun schedule(context: Context, worker: Class<out ListenableWorker>, onFailure: (Throwable) -> Unit) {
        WorkManager.getInstance(context)
            .enqueueUniqueWork(WORK_NAME, ExistingWorkPolicy.APPEND_OR_REPLACE, OneTimeWorkRequest.Builder(worker).build())
            .onFailure(onFailure)
    }

    private fun log(what: String, error: Throwable?) {
        Log.w(TAG, what, error)
    }
}
