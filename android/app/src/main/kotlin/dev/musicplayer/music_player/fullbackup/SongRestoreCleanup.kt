package dev.musicplayer.music_player.fullbackup

import android.os.Build
import androidx.annotation.RequiresApi
import dev.musicplayer.music_player.songfile.HalfFile

/** For the end of one new file, whole or not: only one that has its own name stays. */
@RequiresApi(Build.VERSION_CODES.Q)
internal fun SongRestoreNotes.end(temporaryName: String, isNamed: Boolean, target: RestoredSongTarget) {
    // By its temporary name, never by its address: after a failure while naming it may be a whole file.
    if (isNamed || target.removeHalfFile(temporaryName) != HalfFile.UNREACHABLE) forget(temporaryName) else leaveForCleanup(temporaryName)
}

/** Deletes what a closed app left of its restores: half songs and small backups. For the app's start; blocking. */
class SongRestoreCleanup(private val notes: SongRestoreNotes, private val target: RestoredSongTarget) {
    /** Leaves alone what this run of the app is writing. */
    fun cleanUp() {
        notes.smallZipsOfEarlierRuns().forEach { it.delete() }
        for (temporaryName in notes.ofEndedRestores()) {
            // Not there: it was never made, or has got its own name and is a whole song.
            if (target.removeHalfFile(temporaryName) != HalfFile.UNREACHABLE) notes.forget(temporaryName)
        }
    }
}
