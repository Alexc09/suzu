package dev.musicplayer.music_player.fullbackup

import android.content.Context
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.UUID
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * The note "songs are back, playlists wait" on the disk, one at most, until [forget]. Each restore has a folder of its
 * own for its small backup and the list of its songs; the note names the folder that counts, in one step. So the app
 * may end at any moment: the next [cleanUp] deletes every folder that is not named.
 *
 * Android's own backup leaves the folders out, and Android does not delete them to make room, as it does in the cache.
 * Blocking. Thread-safe; the process needs only one ([FullBackupWork]).
 */
class WaitingRestoreNote(
    context: Context,
    private val appRun: String = SongRestoreNotes.THIS_APP_RUN,
    private val writtenSongs: WrittenSongsNote = WrittenSongsNote(context),
    private val syncToDisk: (FileOutputStream) -> Unit = { it.fd.sync() },
) {
    private val preferences by lazy { context.getSharedPreferences(FILE, Context.MODE_PRIVATE) }
    private val folders = File(context.noBackupFilesDir, "full-backup-restore")

    /** Takes over [smallZip] for a new restore and returns its id. Throws [IOException], with [smallZip] still there. */
    fun begin(smallZip: File): String {
        val id = "$appRun-${UUID.randomUUID()}"
        val folder = folderOf(id)
        if (!folder.mkdirs()) throw IOException("No folder for the restore")
        try {
            smallZip.moveSmallZipTo(File(folder, SMALL_ZIP))
        } catch (e: IOException) {
            folder.deleteRecursively()
            throw e
        }
        return id
    }

    /** The restore [id] ended without a note. */
    @Synchronized
    fun discard(id: String) {
        if (id != notedId()) folderOf(id).deleteRecursively()
    }

    /**
     * All [songs] of the restore [id] are through, those that were never in the backup too: from now on its playlists wait, and those of an earlier restore don't
     * any more. Throws [IOException] when that is not on the disk; an earlier note then stays.
     */
    @Synchronized
    fun write(id: String, songs: List<PlacedSong>) {
        val folder = folderOf(id)
        val pieces = songs.chunked(SONGS_IN_PIECE)
        pieces.forEachIndexed { index, piece -> writeSynced(File(folder, pieceName(index)), jsonOf(piece).toString()) }
        FileOutputStream(File(folder, SMALL_ZIP), true).use(syncToDisk)
        val outcomes = songs.map { it.outcome }
        val note = JSONObject()
            .put(ID, id)
            .put(PIECE_COUNT, pieces.size)
            .put(ADDED, outcomes.count { it is SongOutcome.Here && it.isNew })
            .put(HERE_ALREADY, outcomes.count { it is SongOutcome.Here && !it.isNew })
            .put(LEFT_OUT, outcomes.count { it is SongOutcome.Missing })
        val earlier = notedId()
        val earlierNote = preferences.getString(NOTE, null)
        if (!preferences.edit().putString(NOTE, note.toString()).commit()) {
            // In memory it counts already.
            preferences.edit().putString(NOTE, earlierNote).commit()
            throw IOException("The note of the restore could not be written")
        }
        if (earlier != null && earlier != id) folderOf(earlier).deleteRecursively()
    }

    /** Null when no playlists wait. */
    @Synchronized
    fun read(): WaitingRestore? {
        val note = notedJson() ?: return null
        val id = note.getString(ID)
        val smallZip = File(folderOf(id), SMALL_ZIP)
        if (!smallZip.exists()) return null
        return WaitingRestore(
            id,
            smallZip,
            note.getInt(PIECE_COUNT),
            added = note.getInt(ADDED),
            hereAlready = note.getInt(HERE_ALREADY),
            leftOut = note.getInt(LEFT_OUT),
        )
    }

    /** The songs of piece [index], at most [SONGS_IN_PIECE], in the order of the backup. Throws [IOException] when they can't be read. */
    @Synchronized
    fun songs(id: String, index: Int): List<PlacedSong> {
        if (id != notedId()) throw IOException("No playlists of this restore wait")
        try {
            val songs = JSONArray(File(folderOf(id), pieceName(index)).readText())
            return List(songs.length()) { placedSongOf(songs.getJSONObject(it)) }
        } catch (e: JSONException) {
            throw IOException("The list of songs is damaged", e)
        } catch (e: IllegalArgumentException) {
            throw IOException("The list of songs is of another version", e)
        }
    }

    /**
     * The playlists of [id] are restored, or not wanted. Nothing happens to the note of another restore. Throws
     * [IOException] when that is not on the disk; the playlists then still wait.
     */
    @Synchronized
    fun forget(id: String) {
        if (id != notedId()) return
        // First: when the rest fails, what the note itself says of each song still counts.
        writtenSongs.forgetAll()
        val note = preferences.getString(NOTE, null)
        if (!preferences.edit().remove(NOTE).commit()) {
            // In memory it is gone already.
            preferences.edit().putString(NOTE, note).commit()
            throw IOException("The note of the restore could not be removed")
        }
        folderOf(id).deleteRecursively()
    }

    /** For the app's start: deletes what restores of earlier runs left, except for what waits. */
    @Synchronized
    fun cleanUp() {
        val earlier = folders.listFiles().orEmpty().filterNot { it.name.startsWith(appRun) }
        val waiting = notedId()
        earlier.filterNot { it.name == waiting }.forEach { it.deleteRecursively() }
    }

    private fun folderOf(id: String) = File(folders, id)

    private fun pieceName(index: Int) = "songs-$index.json"

    private fun notedId(): String? = notedJson()?.getString(ID)

    private fun notedJson(): JSONObject? =
        try {
            preferences.getString(NOTE, null)?.let(::JSONObject)?.takeIf { note -> KEYS.all(note::has) }
        } catch (e: JSONException) {
            null
        }

    private fun writeSynced(file: File, text: String) = FileOutputStream(file).use {
        it.write(text.toByteArray())
        syncToDisk(it)
    }

    private fun jsonOf(songs: List<PlacedSong>) = JSONArray(
        songs.map { (path, outcome) ->
            val json = JSONObject().put(PATH, path)
            when (outcome) {
                is SongOutcome.Here -> json.put(PATH_HERE, outcome.path).put(IS_NEW, outcome.isNew)
                is SongOutcome.Missing -> json.put(PROBLEM, outcome.problem.name).put(IN_THE_WAY, outcome.fileInTheWay)
            }
        },
    )

    private fun placedSongOf(json: JSONObject): PlacedSong {
        val outcome = if (json.has(PATH_HERE)) {
            SongOutcome.Here(json.getString(PATH_HERE), json.getBoolean(IS_NEW))
        } else {
            val inTheWay = if (json.has(IN_THE_WAY)) json.getString(IN_THE_WAY) else null
            SongOutcome.Missing(SongProblem.valueOf(json.getString(PROBLEM)), inTheWay)
        }
        return PlacedSong(json.getString(PATH), outcome)
    }

    companion object {
        /** With two long paths for each song a piece stays far below 1 MB. */
        const val SONGS_IN_PIECE = 500

        private const val FILE = "waiting_restore"
        private const val NOTE = "note"
        private const val SMALL_ZIP = "small.zip"
        private const val ID = "id"
        private const val PIECE_COUNT = "pieceCount"
        private const val ADDED = "added"
        private const val HERE_ALREADY = "hereAlready"
        private const val LEFT_OUT = "leftOut"
        private val KEYS = listOf(ID, PIECE_COUNT, ADDED, HERE_ALREADY, LEFT_OUT)
        private const val PATH = "path"
        private const val PATH_HERE = "pathHere"
        private const val IS_NEW = "isNew"
        private const val PROBLEM = "problem"
        private const val IN_THE_WAY = "inTheWay"
    }
}
