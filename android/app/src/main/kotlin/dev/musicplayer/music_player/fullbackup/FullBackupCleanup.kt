package dev.musicplayer.music_player.fullbackup

import android.net.Uri
import dev.musicplayer.music_player.songfile.HalfFile
import dev.musicplayer.music_player.songfile.SongFileTarget
import java.io.IOException

/** Deletes what a closed app left of its full backups, and nothing else. Blocking. */
class FullBackupCleanup(private val notes: FullBackupNotes, private val targetOf: (Uri) -> SongFileTarget) {
    /**
     * For the app's start and before each backup. A backup that this run of the app is writing is left alone. The note
     * of a folder that can't be reached now (a card taken out) stays, however long that takes: its half file can be as
     * large as all songs together.
     */
    fun cleanUp() = synchronized(ONE_AT_A_TIME) {
        notes.smallZipsOfEarlierRuns().forEach { it.delete() }
        notes.ofEndedBackups().filterNot { it.isCleared }.forEach(::clear)
    }

    /** Cleans up; then the planned name of a backup that the app's end cut off, once. */
    fun takeInterrupted(): String? = synchronized(ONE_AT_A_TIME) {
        cleanUp()
        // Out of reach while it was getting its name: it may be whole, which only the folder can say.
        val interrupted = notes.ofEndedBackups().filter { !it.isTold && (it.isCleared || !it.isPublishing) }
        interrupted.forEach { if (it.isCleared) notes.forget(it) else writeOrRepeat(it.copy(isTold = true)) }
        interrupted.lastOrNull()?.fileName
    }

    private fun clear(note: FullBackupNote) {
        val halfFile = targetOf(note.treeUri).removeHalfFile(note.temporaryName)
        if (halfFile == HalfFile.UNREACHABLE) return
        // While publishing, a half file that is not there has got its own name: it was saved.
        val wasSaved = note.isPublishing && halfFile == HalfFile.NOT_THERE
        if (note.isTold || wasSaved) notes.forget(note) else writeOrRepeat(note.copy(isCleared = true, isPublishing = false))
    }

    private fun writeOrRepeat(note: FullBackupNote) {
        try {
            notes.write(note)
        } catch (e: IOException) {
            // A full storage: the old note is still on the disk, so a later clean-up does this again.
        }
    }

    private companion object {
        /** Two at once could each see half of the other's work, and take a cut-off backup for a saved one. */
        val ONE_AT_A_TIME = Any()
    }
}
