package dev.musicplayer.music_player.extras

import android.util.Log
import java.io.File
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * The list a queue came from, for the app's "Playing from". [kind] is the name of a Dart ListSource
 * ("playlist"); [id] says which playlist, smart playlist or mix. [name] is null when only the app
 * has a word for the list (Favourites).
 */
data class QueueList(val kind: String, val name: String? = null, val id: Long? = null)

/** A queue the playback service set up by itself (not on the app's command). [list] is null for the whole library. */
data class QueueReplacement(val songIds: List<Long>, val source: String, val list: QueueList? = null)

/**
 * Tells the app when the playback service replaced the queue itself: the widget's "Shuffle all"
 * and every list, song or Shuffle all started from Android Auto. Without it the app's "Playing
 * from", shuffle and queue page would keep showing the old list.
 *
 * The change is kept until the app has it: [onChanged] delivers it while the app runs (and
 * [clear] drops it once delivered), and [take] hands it over at start-up when the app was not
 * running, like [OpenRequests]. After [keepIn] it is also kept in a file, as the saved queue is, so
 * it is still there when Android ended the process in the meantime.
 */
class QueueReplacements {
    private var pending: QueueReplacement? = null
    private var file: File? = null

    /** One thread, so the file always ends up with the last change. */
    private val fileThread: ExecutorService by lazy { Executors.newSingleThreadExecutor() }

    /** Called (on the thread that reported) with each new change while the app runs. */
    @Volatile
    var onChanged: ((QueueReplacement) -> Unit)? = null

    /** Keeps the change in [folder] too, from now on. */
    @Synchronized
    fun keepIn(folder: File) {
        if (file == null) file = File(folder, FILE_NAME)
    }

    /** The service replaced the queue with [songIds] (the app's song ids, in queue order), from [list]. */
    fun report(songIds: List<Long>, source: String, list: QueueList? = null) {
        val change = QueueReplacement(songIds, source, list)
        synchronized(this) {
            pending = change
            onFile { write(it, change) }
        }
        onChanged?.invoke(change)
    }

    /** The app has [change]: forget it, unless a newer one came meanwhile. */
    @Synchronized
    fun clear(change: QueueReplacement) {
        if (pending !== change) return
        pending = null
        onFile(File::delete)
    }

    /** The last change the app has not received, once. Reads a file: call it off the main thread. */
    @Synchronized
    fun take(): QueueReplacement? {
        val kept = file
        val change = pending ?: kept?.let { fileThread.submit<QueueReplacement?> { read(it) }.get() }
        pending = null
        onFile(File::delete)
        return change
    }

    private fun onFile(action: (File) -> Unit) {
        val file = file ?: return
        fileThread.execute { action(file) }
    }

    private fun write(file: File, change: QueueReplacement) {
        val json = JSONObject().put("songIds", JSONArray(change.songIds)).put("source", change.source)
        change.list?.let { json.put("list", JSONObject().put("kind", it.kind).putOpt("name", it.name).putOpt("id", it.id)) }
        try {
            val temporary = File(file.path + ".tmp")
            temporary.writeText(json.toString())
            if (!temporary.renameTo(file)) throw IOException("Could not rename $temporary")
        } catch (e: IOException) {
            // The app still gets it while this process lives. An older change must not come back.
            Log.w(TAG, "The new queue's list was not saved", e)
            file.delete()
        }
    }

    private fun read(file: File): QueueReplacement? {
        if (!file.exists()) return null
        return try {
            val json = JSONObject(file.readText())
            val songIds = json.getJSONArray("songIds")
            QueueReplacement(
                songIds = List(songIds.length(), songIds::getLong),
                source = json.getString("source"),
                list = json.optJSONObject("list")?.let { list ->
                    QueueList(
                        kind = list.getString("kind"),
                        name = if (list.has("name")) list.getString("name") else null,
                        id = if (list.has("id")) list.getLong("id") else null,
                    )
                },
            )
        } catch (e: IOException) {
            unreadable(e)
        } catch (e: JSONException) {
            unreadable(e)
        }
    }

    private fun unreadable(error: Exception): QueueReplacement? {
        Log.w(TAG, "The saved queue change could not be read", error)
        return null
    }

    companion object {
        const val WIDGET_SHUFFLE_ALL = "widgetShuffleAll"
        const val CAR_SHUFFLE_ALL = "carShuffleAll"

        /** Android Auto started a list or one song; [QueueReplacement.list] says which. */
        const val CAR_LIST = "carList"

        private const val TAG = "QueueReplacements"
        private const val FILE_NAME = "queue_replacement.json"

        val inThisProcess = QueueReplacements()
    }
}
