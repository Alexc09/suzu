package dev.musicplayer.music_player.fullbackup

import android.content.Context
import android.net.Uri
import java.io.File
import java.io.IOException
import java.util.UUID
import org.json.JSONException
import org.json.JSONObject

/** The note of a full backup that is being written. */
data class FullBackupNote(
    val id: String,
    /** The name the backup is to get. */
    val fileName: String,
    /** The picked folder. */
    val treeUri: Uri,
    /** The name of the half file in the folder. No other file has it, so this one may be deleted. */
    val temporaryName: String,
    val startedAtMs: Long,
    /** Which run of the app writes the backup; [FullBackupNotes.NO_RUN] once that has ended. */
    val appRun: String,
    /** The backup is whole and gets its own name now. */
    val isPublishing: Boolean = false,
    /** Nothing is left in the folder; the note only waits until the user is told. */
    val isCleared: Boolean = false,
    /** The user knows how this backup ended. */
    val isTold: Boolean = false,
)

/**
 * The notes of all unfinished full backups, on the disk before the first byte of the zip is, and the app's own folder
 * for the small backups that go into them. See [FullBackupCleanup].
 */
class FullBackupNotes(
    context: Context,
    private val appRun: String = THIS_APP_RUN,
    private val nowMs: () -> Long = System::currentTimeMillis,
) {
    private val preferences = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    /** Android's own backup leaves this place out. */
    val smallZipFolder = File(context.noBackupFilesDir, "full-backup")

    /** A free place for a small backup, until the full one is written. The next run of the app deletes what is left there. */
    fun newSmallZip(): File {
        smallZipFolder.mkdirs()
        return File(smallZipFolder, "$appRun-${UUID.randomUUID()}$ENDING")
    }

    /**
     * Moves [from] to a place of [newSmallZip], or copies and deletes it where Android can't move it. Throws
     * [IOException], with [from] still there, when it can do neither.
     */
    fun takeSmallZip(from: File): File {
        val taken = newSmallZip()
        if (from.renameTo(taken)) return taken
        try {
            from.copyTo(taken)
        } catch (e: IOException) {
            taken.delete()
            throw e
        }
        from.delete()
        return taken
    }

    fun smallZipsOfEarlierRuns(): List<File> = smallZipFolder.listFiles().orEmpty().filterNot { it.name.startsWith(appRun) }

    /** Notes a new backup. Throws [IOException] when the note does not get to the disk. */
    fun begin(fileName: String, treeUri: Uri): FullBackupNote = FullBackupNote(
        id = UUID.randomUUID().toString(),
        fileName = fileName,
        treeUri = treeUri,
        temporaryName = "suzu-${UUID.randomUUID()}$ENDING",
        startedAtMs = nowMs(),
        appRun = appRun,
    ).also(::write)

    /** Waits for the disk (commit): the app can be closed at any moment after this. */
    fun write(note: FullBackupNote) {
        if (!preferences.edit().putString(note.id, note.toJson()).commit()) {
            throw IOException("The note of the full backup could not be written")
        }
    }

    /** The backup failed and the user is told, but its half file could not be deleted: every clean-up tries again. */
    fun leaveForCleanup(note: FullBackupNote) = write(note.copy(appRun = NO_RUN, isTold = true))

    fun forget(note: FullBackupNote) {
        preferences.edit().remove(note.id).commit()
    }

    /** All notes but those of backups that this run of the app may still be writing, oldest first. */
    fun ofEndedBackups(): List<FullBackupNote> =
        preferences.all.keys.mapNotNull(::read).filter { it.appRun != appRun }.sortedBy { it.startedAtMs }

    private fun read(id: String): FullBackupNote? =
        try {
            preferences.getString(id, null)?.let { noteOf(id, JSONObject(it)) }
        } catch (e: JSONException) {
            // Without its content the note says nothing about any file.
            preferences.edit().remove(id).commit()
            null
        }

    private fun FullBackupNote.toJson(): String = JSONObject()
        .put(FILE_NAME, fileName)
        .put(TREE_URI, treeUri.toString())
        .put(TEMPORARY_NAME, temporaryName)
        .put(STARTED_AT_MS, startedAtMs)
        .put(APP_RUN, appRun)
        .put(IS_PUBLISHING, isPublishing)
        .put(IS_CLEARED, isCleared)
        .put(IS_TOLD, isTold)
        .toString()

    private fun noteOf(id: String, json: JSONObject) = FullBackupNote(
        id = id,
        fileName = json.getString(FILE_NAME),
        treeUri = Uri.parse(json.getString(TREE_URI)),
        temporaryName = json.getString(TEMPORARY_NAME),
        startedAtMs = json.getLong(STARTED_AT_MS),
        appRun = json.getString(APP_RUN),
        isPublishing = json.getBoolean(IS_PUBLISHING),
        isCleared = json.getBoolean(IS_CLEARED),
        isTold = json.getBoolean(IS_TOLD),
    )

    companion object {
        const val NO_RUN = ""

        /** New each time Android starts the app's process. */
        private val THIS_APP_RUN = UUID.randomUUID().toString()

        private const val ENDING = ".zip"
        private const val FILE = "unfinished_full_backups"
        private const val FILE_NAME = "fileName"
        private const val TREE_URI = "treeUri"
        private const val TEMPORARY_NAME = "temporaryName"
        private const val STARTED_AT_MS = "startedAtMs"
        private const val APP_RUN = "appRun"
        private const val IS_PUBLISHING = "isPublishing"
        private const val IS_CLEARED = "isCleared"
        private const val IS_TOLD = "isTold"
    }
}
