package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.songfile.HalfFile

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
