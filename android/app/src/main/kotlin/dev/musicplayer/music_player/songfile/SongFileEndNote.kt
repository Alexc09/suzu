package dev.musicplayer.music_player.songfile

import android.content.Context
import android.net.Uri
import android.util.Log
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * How the last save ended, on the disk until the user has seen it: Android may end the app's process first. A save
 * that was cut off has no end; [SongFileCleanup] tells of that one. Blocking.
 */
class SongFileEndNote(context: Context) {
    private val preferences = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    /**
     * Notes [end], or forgets the noted one: null, or an end that needs no note. The user made a cancel, and a failed
     * save with a kept copy still has its [UnfinishedSongFile].
     */
    fun write(end: SongFileState?) {
        val text = when (end) {
            is SongFileState.Saved -> end.toJson().toString()
            is SongFileState.Failed -> if (end.onlyCopies) null else end.toJson().toString()
            else -> null
        }
        val isOnDisk = preferences.edit().putString(END, text).commit()
        if (!isOnDisk) Log.w(TAG, "The end of the save was not noted")
    }

    fun read(): SongFileState? = try {
        preferences.getString(END, null)?.let { endOf(JSONObject(it)) }
    } catch (e: JSONException) {
        null
    } catch (e: IllegalArgumentException) {
        // A name of another version of the app.
        null
    }

    private fun SongFileState.toJson(): JSONObject {
        val json = JSONObject()
            .put(SONG_ID, songId)
            .put(TITLE, title)
            .put(FILE_NAME, fileName)
            .put(TREE_URI, treeUri?.toString())
            .put(WITH_EQUALIZER, withEqualizer)
        if (this is SongFileState.Failed) json.put(PROBLEM, problem.name)
        if (this is SongFileState.Saved) {
            json.put(SAVED_URI, file.file.toString())
                .put(SAVED_NAME, file.fileName)
                .put(SAVED_BYTES, file.bytes)
                .put(MEDIA_STORE_ID, file.mediaStoreId)
                .put(MISSING_TAGS, JSONArray(missingTags.map { it.name }))
        }
        return json
    }

    private fun endOf(json: JSONObject): SongFileState {
        val songId = json.getLong(SONG_ID)
        val title = json.getString(TITLE)
        val fileName = json.getString(FILE_NAME)
        val treeUri = if (json.has(TREE_URI)) Uri.parse(json.getString(TREE_URI)) else null
        val withEqualizer = json.getBoolean(WITH_EQUALIZER)
        if (json.has(PROBLEM)) {
            val problem = SongFileProblem.valueOf(json.getString(PROBLEM))
            return SongFileState.Failed(songId, title, fileName, treeUri, withEqualizer, problem, onlyCopies = false)
        }
        val file = SavedSongFile(
            file = Uri.parse(json.getString(SAVED_URI)),
            fileName = json.getString(SAVED_NAME),
            bytes = json.getLong(SAVED_BYTES),
            mediaStoreId = if (json.has(MEDIA_STORE_ID)) json.getLong(MEDIA_STORE_ID) else null,
        )
        val missing = json.getJSONArray(MISSING_TAGS)
        val missingTags = (0 until missing.length()).mapTo(HashSet()) { SongFileTagPart.valueOf(missing.getString(it)) }
        return SongFileState.Saved(songId, title, fileName, treeUri, withEqualizer, file, missingTags)
    }

    private companion object {
        const val TAG = "SongFileEndNote"
        const val FILE = "song_file_end"
        const val END = "end"
        const val SONG_ID = "songId"
        const val TITLE = "title"
        const val FILE_NAME = "fileName"
        const val TREE_URI = "treeUri"
        const val WITH_EQUALIZER = "withEqualizer"
        const val PROBLEM = "problem"
        const val SAVED_URI = "savedUri"
        const val SAVED_NAME = "savedName"
        const val SAVED_BYTES = "savedBytes"
        const val MEDIA_STORE_ID = "mediaStoreId"
        const val MISSING_TAGS = "missingTags"
    }
}
