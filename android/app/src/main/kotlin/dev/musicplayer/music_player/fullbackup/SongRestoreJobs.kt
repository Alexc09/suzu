package dev.musicplayer.music_player.fullbackup

import android.net.Uri
import android.os.Build
import androidx.annotation.ChecksSdkIntAtLeast
import java.io.IOException

/** [id]: from [WaitingRestoreNote.begin]. [songCount]: how many songs are to be added, as far as it is known. */
class SongRestoreOrder(val id: String, val zip: Uri, val songCount: Int, val limits: RestoreLimits)

/**
 * Puts the songs of full backups back. When every song is through, the note [waiting] is on the disk before [state] says
 * so. Any other end leaves the songs that are whole, and no note. [restore] is that of [SongRestorer], [cleanUp] deletes
 * the half songs of earlier runs ([SongRestoreCleanup]).
 */
class SongRestoreJobs(
    note: SongRestoreStateNote,
    schedule: (onFailure: (Throwable) -> Unit) -> Unit,
    private val restore: (SongRestoreOrder, isStopped: () -> Boolean, onProgress: (SongRestoreProgress) -> Unit) -> SongRestoreEnd,
    private val waiting: WaitingRestoreNote,
    private val cleanUp: () -> Unit,
    turn: FullBackupTurn,
    logFailure: (String, Throwable?) -> Unit = { _, _ -> },
) : OneAtATimeJobs<SongRestoreOrder, SongRestoreState>(note, schedule, turn, "restore of songs", logFailure) {
    override fun firstStateOf(order: SongRestoreOrder) = SongRestoreState.Running(order.id, songsDone = 0, order.songCount, percent = 0)

    override fun stopped(order: SongRestoreOrder) = SongRestoreState.Ended(SongRestoreEnding.Stopped, addedSongs = 0)

    /** Breaking off anywhere, it can't say what is back already. */
    override fun failed(order: SongRestoreOrder, reason: String) = SongRestoreState.Ended(SongRestoreEnding.Failed(reason), addedSongs = null)

    override fun work(order: SongRestoreOrder, signs: StopSigns, onStep: (SongRestoreState) -> Unit): SongRestoreState {
        var steps: FullBackupProgress? = null
        val end = restore(order, signs.isStopped) { progress ->
            val thinned = steps ?: FullBackupProgress(progress.songCount, progress.totalBytes) { songsDone, percent ->
                onStep(SongRestoreState.Running(order.id, songsDone, progress.songCount, percent))
            }.also { steps = it }
            thinned.report(progress.songsDone, progress.copiedBytes)
        }
        val ending = when (val stop = end.stop) {
            null -> noteSongsBack(order, end)
            RestoreStop.Asked -> if (signs.isStoppedByUser()) SongRestoreEnding.Stopped else SongRestoreEnding.CutOff
            is RestoreStop.NoRoom -> SongRestoreEnding.NoRoom(stop.neededBytes, stop.freeBytes)
            is RestoreStop.ZipGone -> SongRestoreEnding.ZipGone.also { logFailure("The backup can't be read: ${stop.reason}", null) }
            is RestoreStop.Failed -> SongRestoreEnding.Failed(stop.reason).also { logFailure("The restore of songs failed: ${stop.reason}", null) }
        }
        return SongRestoreState.Ended(ending, end.songs.count { (it.outcome as? SongOutcome.Here)?.isNew == true })
    }

    private fun noteSongsBack(order: SongRestoreOrder, end: SongRestoreEnd): SongRestoreEnding =
        try {
            waiting.write(order.id, end.songs.map { PlacedSong(it.song.path, it.outcome) } + end.neverInBackup)
            SongRestoreEnding.SongsBack
        } catch (e: IOException) {
            logFailure("The songs are back, but that could not be noted", e)
            SongRestoreEnding.Failed(e.toString())
        }

    override fun letGo(order: SongRestoreOrder, end: SongRestoreState) = waiting.discard(order.id)

    override fun lookBack(isNews: Boolean): (SongRestoreState?) -> SongRestoreState? {
        try {
            cleanUp()
        } catch (e: RuntimeException) {
            logFailure("Old restores were not cleaned up", e)
        }
        waiting.cleanUp()
        val noted = waiting.read()
        return { unended ->
            when {
                unended !is SongRestoreState.Running -> null
                // The app ended between the note and the end.
                unended.id == noted?.id -> SongRestoreState.Ended(SongRestoreEnding.SongsBack, noted.added)
                else -> SongRestoreState.Ended(SongRestoreEnding.CutOff, addedSongs = null)
            }
        }
    }

    companion object {
        /** Older versions let the app write no song into a folder of the user. */
        @get:ChecksSdkIntAtLeast(api = Build.VERSION_CODES.Q)
        val canRestoreSongs: Boolean get() = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
    }
}
