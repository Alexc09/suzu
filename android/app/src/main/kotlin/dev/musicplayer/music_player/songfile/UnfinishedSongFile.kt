package dev.musicplayer.music_player.songfile

import android.content.Context
import android.net.Uri
import org.json.JSONException
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.util.UUID

/** The note of a song file that is being written. */
data class UnfinishedSongFile(
    val id: String,
    /** The name asked for, with its ending. */
    val fileName: String,
    /** The picked folder; null for Music/Suzu. */
    val treeUri: Uri?,
    /** The name of the half file in the folder. No other file has it, so this one may be deleted. */
    val temporaryName: String,
    val startedAtMs: Long,
    /** Which run of the app wrote the note. */
    val appRun: String,
    /** The file is whole and gets its own name now. */
    val isPublishing: Boolean = false,
    /** The app's end cut the save off, which is certain now. */
    val isInterrupted: Boolean = false,
    /** The user knows how this save ended. */
    val isTold: Boolean = false,
)

/**
 * The notes of all unfinished song files, on the disk before the first byte of a file is. They hold
 * what is needed to clear up after an app that was closed; see [SongFileCleanup].
 */
class UnfinishedSongFiles(
    context: Context,
    private val appRun: String = THIS_APP_RUN,
    private val nowMs: () -> Long = System::currentTimeMillis,
) {
    private val preferences = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    /** Holds the whole file until it is copied into the folder. */
    val privateFolder = File(context.noBackupFilesDir, "song-file")

    /**
     * Holds a second copy while it gets its tags. Next to [privateFolder], so that a checked copy is moved there in one
     * step.
     */
    val tagFolder = File(context.noBackupFilesDir, "song-file-tags")

    /** Notes a new save. Throws [IOException] when the note does not get to the disk. */
    fun begin(fileName: String, treeUri: Uri?): UnfinishedSongFile {
        val note = UnfinishedSongFile(
            id = newId(),
            fileName = fileName,
            treeUri = treeUri,
            temporaryName = temporaryNameFor(fileName),
            startedAtMs = nowMs(),
            appRun = appRun,
        )
        write(note)
        privateFolder.mkdirs()
        return note
    }

    /** Another try to copy the file, maybe under another name or into another folder. */
    fun beginCopy(note: UnfinishedSongFile): UnfinishedSongFile =
        note.copy(temporaryName = temporaryNameFor(note.fileName), isPublishing = false, isTold = false)
            .also(::write)

    /**
     * Keeps a note of a half file that could not be deleted, apart from the save itself, which can
     * be tried again in another folder.
     */
    fun leaveForNextStart(note: UnfinishedSongFile) =
        write(note.copy(id = newId(), isPublishing = false, isTold = true))

    /** Waits for the disk (commit): the app can be closed at any moment after this. */
    fun write(note: UnfinishedSongFile) {
        val isOnDisk = preferences.edit().putString(note.id, note.toJson()).commit()
        if (!isOnDisk) throw IOException("The note of the song file could not be written")
    }

    /** The app's own copy of the file; the encoder writes into it. */
    fun privateFile(note: UnfinishedSongFile) = File(privateFolder, note.id)

    /** The save has ended, and nobody will try it again: the app's own copy goes too. */
    fun forget(note: UnfinishedSongFile) {
        privateFile(note).delete()
        preferences.edit().remove(note.id).commit()
    }

    /** What earlier runs of the app left, oldest first. A save of this run may still be going on. */
    fun fromEarlierRuns(): List<UnfinishedSongFile> =
        preferences.all.keys.mapNotNull(::read).filter { it.appRun != appRun }.sortedBy { it.startedAtMs }

    /** Whether a save of this run is going on, or waits for another try. */
    fun hasAnyOfThisRun(): Boolean = preferences.all.keys.mapNotNull(::read).any { it.appRun == appRun }

    private fun read(id: String): UnfinishedSongFile? =
        try {
            preferences.getString(id, null)?.let { noteOf(id, JSONObject(it)) }
        } catch (e: JSONException) {
            // Without its content the note says nothing about any file.
            preferences.edit().remove(id).commit()
            null
        }

    private fun temporaryNameFor(fileName: String) = "suzu-${newId()}.${fileName.substringAfterLast('.')}"

    private fun newId() = UUID.randomUUID().toString()

    private fun UnfinishedSongFile.toJson(): String = JSONObject()
        .put(FILE_NAME, fileName)
        .put(TREE_URI, treeUri?.toString())
        .put(TEMPORARY_NAME, temporaryName)
        .put(STARTED_AT_MS, startedAtMs)
        .put(APP_RUN, appRun)
        .put(IS_PUBLISHING, isPublishing)
        .put(IS_INTERRUPTED, isInterrupted)
        .put(IS_TOLD, isTold)
        .toString()

    private fun noteOf(id: String, json: JSONObject) = UnfinishedSongFile(
        id = id,
        fileName = json.getString(FILE_NAME),
        treeUri = if (json.has(TREE_URI)) Uri.parse(json.getString(TREE_URI)) else null,
        temporaryName = json.getString(TEMPORARY_NAME),
        startedAtMs = json.getLong(STARTED_AT_MS),
        appRun = json.getString(APP_RUN),
        isPublishing = json.getBoolean(IS_PUBLISHING),
        isInterrupted = json.getBoolean(IS_INTERRUPTED),
        isTold = json.getBoolean(IS_TOLD),
    )

    private companion object {
        /** New each time Android starts the app's process. */
        val THIS_APP_RUN = UUID.randomUUID().toString()

        const val FILE = "unfinished_song_files"
        const val FILE_NAME = "fileName"
        const val TREE_URI = "treeUri"
        const val TEMPORARY_NAME = "temporaryName"
        const val STARTED_AT_MS = "startedAtMs"
        const val APP_RUN = "appRun"
        const val IS_PUBLISHING = "isPublishing"
        const val IS_INTERRUPTED = "isInterrupted"
        const val IS_TOLD = "isTold"
    }
}

/** Deletes what a closed app left of its song files, and nothing else. Blocking. */
class SongFileCleanup(
    private val unfinished: UnfinishedSongFiles,
    private val targetOf: (Uri?) -> SongFileTarget?,
) {
    /** For the app's start and before each save. A save of this run of the app is left alone. */
    fun cleanUp() {
        // An app that was closed while it wrote the tags leaves a file as large as the song there.
        if (!unfinished.hasAnyOfThisRun()) unfinished.tagFolder.deleteRecursively()
        val outOfReach = unfinished.fromEarlierRuns().filter { !it.isInterrupted }.filterNot(::isCleared)
        // A folder that never comes back must not keep notes for ever.
        outOfReach.dropLast(MAX_NOTES_OUT_OF_REACH).forEach(unfinished::forget)
    }

    /** Cleans up; then the name of a file that the app's end cut off, once. */
    fun takeInterrupted(): String? {
        cleanUp()
        val interrupted = unfinished.fromEarlierRuns().filter { it.isInterrupted }
        interrupted.forEach(unfinished::forget)
        return interrupted.lastOrNull()?.fileName
    }

    /** False when the folder can't be reached now (a card taken out): a later start tries again. */
    private fun isCleared(note: UnfinishedSongFile): Boolean {
        unfinished.privateFile(note).delete()
        val halfFile = targetOf(note.treeUri)?.removeHalfFile(note.temporaryName) ?: HalfFile.UNREACHABLE
        // While publishing, a half file that is not there has got its own name: it was saved.
        val wasSaved = note.isPublishing && halfFile == HalfFile.NOT_THERE
        val isSaveKnown = !note.isPublishing || halfFile != HalfFile.UNREACHABLE
        if (!note.isTold && isSaveKnown && !wasSaved) {
            tellLater(note, isFileLeft = halfFile == HalfFile.UNREACHABLE)
        } else if (halfFile != HalfFile.UNREACHABLE) {
            unfinished.forget(note)
        }
        return halfFile != HalfFile.UNREACHABLE
    }

    private fun tellLater(note: UnfinishedSongFile, isFileLeft: Boolean) {
        try {
            if (isFileLeft) unfinished.leaveForNextStart(note)
            unfinished.write(note.copy(isInterrupted = true))
        } catch (e: IOException) {
            // A full storage: the old note is still there, so the next start does this again.
        }
    }

    private companion object {
        const val MAX_NOTES_OUT_OF_REACH = 10
    }
}
