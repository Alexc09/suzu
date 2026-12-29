package dev.musicplayer.music_player.fullbackup

import android.content.Context
import dev.musicplayer.music_player.system.makeOwnFolder
import java.io.File
import java.io.IOException
import java.util.UUID

/**
 * The notes of songs that are being put back, on the disk before their file is made: only a noted temporary name may be
 * deleted later. Also the place of the small backups that [FullBackupOpener] makes. See [SongRestoreCleanup].
 */
class SongRestoreNotes(context: Context, private val appRun: String = THIS_APP_RUN) {
    private val preferences = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
    private val smallZipFolder = File(context.cacheDir, "full-backup-restore")

    /** A free place. The next run of the app deletes what is left there. Throws [IOException] without room for its folder. */
    fun newSmallZip(): File {
        smallZipFolder.makeOwnFolder()
        return File(smallZipFolder, "$appRun-${UUID.randomUUID()}.zip")
    }

    fun smallZipsOfEarlierRuns(): List<File> = smallZipFolder.listFiles().orEmpty().filterNot { it.name.startsWith(appRun) }

    /**
     * Notes a new file and returns its temporary name, which no other file has, with the ending of [fileName]. Throws
     * [IOException] when the note does not get to the disk.
     */
    fun begin(fileName: String): String {
        val temporaryName = "suzu-${UUID.randomUUID()}.${fileName.substringAfterLast('.')}"
        if (!preferences.edit().putString(temporaryName, appRun).commit()) {
            throw IOException("The note of the song could not be written")
        }
        return temporaryName
    }

    fun forget(temporaryName: String) {
        preferences.edit().remove(temporaryName).commit()
    }

    /** The half file could not be deleted: every clean-up tries again. */
    fun leaveForCleanup(temporaryName: String) {
        // On a full storage the first note is still there, for the next run of the app.
        preferences.edit().putString(temporaryName, NO_RUN).commit()
    }

    /** The temporary names of all songs but those that this run of the app may still be writing. */
    fun ofEndedRestores(): List<String> = preferences.all.filterValues { it != appRun }.keys.toList()

    companion object {
        private const val FILE = "unfinished_restored_songs"
        private const val NO_RUN = ""

        /** New each time Android starts the app's process. */
        internal val THIS_APP_RUN = UUID.randomUUID().toString()
    }
}
