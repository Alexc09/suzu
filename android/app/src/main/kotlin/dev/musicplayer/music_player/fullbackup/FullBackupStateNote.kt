package dev.musicplayer.music_player.fullbackup

import android.content.Context
import android.net.Uri
import android.util.Log
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * The [FullBackupState] on the disk until the user has seen how the backup ended: Android may end the app's process
 * first. A state that reads as running was cut off by that. Blocking.
 */
class FullBackupStateNote(context: Context) {
    // Made only when it is read or written, which is off the main thread.
    private val preferences by lazy { context.getSharedPreferences(FILE, Context.MODE_PRIVATE) }

    /** Notes [state], or forgets the noted one. Waits for the disk. */
    fun write(state: FullBackupState?) {
        val isOnDisk = preferences.edit().putString(STATE, state?.toJson()?.toString()).commit()
        if (!isOnDisk) Log.w(TAG, "The state of the full backup was not noted")
    }

    fun read(): FullBackupState? = try {
        preferences.getString(STATE, null)?.let { stateOf(JSONObject(it)) }
    } catch (e: JSONException) {
        // Also a kind of end from another version of the app.
        null
    }

    private fun FullBackupState.toJson(): JSONObject {
        val json = JSONObject().put(TREE_URI, treeUri?.toString())
        return when (this) {
            is FullBackupState.Running -> json.put(KIND, RUNNING)
                .put(SONGS_DONE, songsDone)
                .put(SONG_COUNT, songCount)
                .put(PERCENT, percent)
                .put(IS_WRITING, isWriting)
            is FullBackupState.Ended -> json.putEnd(end)
        }
    }

    private fun JSONObject.putEnd(end: FullBackupEnd): JSONObject = when (end) {
        is FullBackupEnd.Saved -> put(KIND, SAVED)
            .put(FILE_NAME, end.fileName)
            .put(SONG_COUNT, end.songCount)
            .put(BYTES, end.bytes)
            .put(LEFT_OUT, jsonOf(end.leftOut))
        is FullBackupEnd.NoRoom -> put(KIND, NO_ROOM).put(NEEDED_BYTES, end.neededBytes).put(FREE_BYTES, end.freeBytes)
        is FullBackupEnd.CardLimit -> put(KIND, CARD_LIMIT).put(NEEDED_BYTES, end.neededBytes)
        FullBackupEnd.FolderGone -> put(KIND, FOLDER_GONE)
        is FullBackupEnd.NoSongReadable -> put(KIND, NO_SONG_READABLE).put(LEFT_OUT, jsonOf(end.leftOut))
        FullBackupEnd.Stopped -> put(KIND, STOPPED)
        is FullBackupEnd.CutOff -> put(KIND, CUT_OFF).put(FILE_NAME, end.fileName)
        is FullBackupEnd.Failed -> put(KIND, FAILED).put(REASON, end.reason)
    }

    private fun stateOf(json: JSONObject): FullBackupState {
        val treeUri = json.textOrNull(TREE_URI)?.let(Uri::parse)
        val end = when (val kind = json.getString(KIND)) {
            RUNNING -> return FullBackupState.Running(
                treeUri ?: throw JSONException("A running backup has a folder"),
                json.getInt(SONGS_DONE),
                json.getInt(SONG_COUNT),
                json.getInt(PERCENT),
                json.getBoolean(IS_WRITING),
            )
            SAVED -> FullBackupEnd.Saved(json.getString(FILE_NAME), json.getInt(SONG_COUNT), json.getLong(BYTES), leftOutOf(json))
            NO_ROOM -> FullBackupEnd.NoRoom(json.getLong(NEEDED_BYTES), if (json.has(FREE_BYTES)) json.getLong(FREE_BYTES) else null)
            CARD_LIMIT -> FullBackupEnd.CardLimit(json.getLong(NEEDED_BYTES))
            FOLDER_GONE -> FullBackupEnd.FolderGone
            NO_SONG_READABLE -> FullBackupEnd.NoSongReadable(leftOutOf(json))
            STOPPED -> FullBackupEnd.Stopped
            CUT_OFF -> FullBackupEnd.CutOff(json.textOrNull(FILE_NAME))
            FAILED -> FullBackupEnd.Failed(json.getString(REASON))
            else -> throw JSONException("Unknown kind $kind")
        }
        return FullBackupState.Ended(treeUri, end)
    }

    private fun JSONObject.textOrNull(name: String): String? = if (has(name)) getString(name) else null

    private fun jsonOf(songs: List<LeftOutSong>) = JSONArray(
        songs.map { JSONObject().put(PATH, it.path).put(TITLE, it.title).put(REASON, it.reason) },
    )

    private fun leftOutOf(json: JSONObject): List<LeftOutSong> {
        val songs = json.getJSONArray(LEFT_OUT)
        return List(songs.length()) {
            val song = songs.getJSONObject(it)
            LeftOutSong(song.getString(PATH), song.getString(TITLE), song.getString(REASON))
        }
    }

    private companion object {
        const val TAG = "FullBackupStateNote"
        const val FILE = "full_backup_state"
        const val STATE = "state"
        const val TREE_URI = "treeUri"
        const val KIND = "kind"
        const val RUNNING = "running"
        const val SAVED = "saved"
        const val NO_ROOM = "noRoom"
        const val CARD_LIMIT = "cardLimit"
        const val FOLDER_GONE = "folderGone"
        const val NO_SONG_READABLE = "noSongReadable"
        const val STOPPED = "stopped"
        const val CUT_OFF = "cutOff"
        const val FAILED = "failed"
        const val SONGS_DONE = "songsDone"
        const val SONG_COUNT = "songCount"
        const val PERCENT = "percent"
        const val IS_WRITING = "isWriting"
        const val FILE_NAME = "fileName"
        const val BYTES = "bytes"
        const val NEEDED_BYTES = "neededBytes"
        const val FREE_BYTES = "freeBytes"
        const val LEFT_OUT = "leftOut"
        const val PATH = "path"
        const val TITLE = "title"
        const val REASON = "reason"
    }
}
