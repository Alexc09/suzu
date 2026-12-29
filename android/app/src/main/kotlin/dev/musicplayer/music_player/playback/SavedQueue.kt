package dev.musicplayer.music_player.playback

import android.content.Context
import android.util.Log
import androidx.media3.common.Player
import com.google.common.util.concurrent.ListenableFuture
import com.google.common.util.concurrent.ListeningExecutorService
import com.google.common.util.concurrent.MoreExecutors
import java.io.File
import java.io.IOException
import java.util.concurrent.Callable
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicReference
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/** The queue as saved for a Play after Android ended the app. [songIds] are in queue order. */
data class SavedQueue(
    val songIds: List<Long>,
    val currentIndex: Int,
    val positionMs: Long,
    /** A Player.RepeatMode. */
    val repeatMode: Int,
) {
    init {
        require(currentIndex in songIds.indices) {
            "Place $currentIndex is outside the ${songIds.size} saved songs"
        }
        require(positionMs >= 0) { "Position $positionMs is below zero" }
        require(repeatMode in REPEAT_MODES) { "Unknown repeat mode $repeatMode" }
    }

    /**
     * Without the current song, wherever it stands in the queue: the next one from its beginning.
     * Null when none is left.
     */
    fun withoutCurrentSong(): SavedQueue? {
        val current = songIds[currentIndex]
        val left = songIds.filter { it != current }
        if (left.isEmpty()) return null
        val keptBefore = songIds.take(currentIndex).count { it != current }
        return copy(songIds = left, currentIndex = keptBefore.coerceAtMost(left.lastIndex), positionMs = 0)
    }

    fun toJson(): String = JSONObject()
        .put(SONG_IDS, JSONArray(songIds))
        .put(CURRENT_INDEX, currentIndex)
        .put(POSITION_MS, positionMs)
        .put(REPEAT_MODE, repeatMode)
        .toString()

    companion object {
        private const val SONG_IDS = "songIds"
        private const val CURRENT_INDEX = "currentIndex"
        private const val POSITION_MS = "positionMs"
        private const val REPEAT_MODE = "repeatMode"
        private val REPEAT_MODES =
            setOf(Player.REPEAT_MODE_OFF, Player.REPEAT_MODE_ONE, Player.REPEAT_MODE_ALL)

        /** Null for a text that is not a saved queue. */
        fun fromJson(json: String): SavedQueue? = try {
            val root = JSONObject(json)
            val ids = root.getJSONArray(SONG_IDS)
            SavedQueue(
                songIds = List(ids.length(), ids::getLong),
                currentIndex = root.getInt(CURRENT_INDEX),
                positionMs = root.getLong(POSITION_MS),
                repeatMode = root.getInt(REPEAT_MODE),
            )
        } catch (e: JSONException) {
            null
        } catch (e: IllegalArgumentException) {
            null
        }
    }
}

/**
 * Keeps the last [SavedQueue] in one small file, on its own thread. Of changes that come faster
 * than they can be written, only the last is.
 *
 * A song can end the whole app while the player opens it (a decoder that crashes), and the queue
 * comes back at every start. So a mark is written before the queue goes into the player and taken
 * away once its song has opened well ([SavedQueueTry]). [TRIES_BEFORE_LEFT_OUT] marks in a row leave the
 * song out; one alone does not, because Android may just have ended the app then.
 */
class SavedQueueStore(
    private val file: File,
    private val background: ListeningExecutorService,
    /** [wasSwipedAwaySince], unless the user keeps the queue: it is forgotten then. */
    private val wasSwipedAwaySince: (timeMs: Long) -> Boolean = { false },
) {
    private val waiting = AtomicReference<SavedQueue?>()

    /** Held while the file changes, so a write of an older queue can't follow a forget. */
    private val changing = Any()

    /** One byte for each try whose song has not opened. A write cut off by a crash can't damage the count. */
    private val triesFile = File(file.path + TRIES_SUFFIX)

    /** This process wrote a mark that still stands: it did not crash. Guarded by [changing]. */
    private var isTrying = false

    /**
     * Null forgets the saved queue at once, before this returns: Android may end the app right
     * after the card is swiped away, and the next start must not bring the queue back. It waits
     * only for a write already running; a queue is written on the store's thread.
     */
    fun save(queue: SavedQueue?) {
        if (queue == null) return forget()
        if (waiting.getAndSet(queue) != null) return
        background.execute { synchronized(changing) { waiting.getAndSet(null)?.let(::write) } }
    }

    private fun forget() {
        synchronized(changing) {
            waiting.set(null)
            file.delete()
            forgetTries()
        }
    }

    private fun forgetTries() {
        triesFile.delete()
        isTrying = false
    }

    /**
     * The saved queue goes into the player next. In the file before this returns, so that a crash a
     * moment later is counted. Blocking: on the store's thread, inside [read].
     */
    fun beginTry() {
        synchronized(changing) {
            if (isTrying) return
            isTrying = true
            try {
                triesFile.appendBytes(byteArrayOf(1))
            } catch (e: IOException) {
                // A full disk must not keep the queue away.
                Log.w(TAG, "The try to bring the queue back was not noted", e)
            }
        }
    }

    /** The song opened, failed in the usual way or was replaced: the count starts anew. */
    fun endTry() = background.execute { synchronized(changing) { forgetTries() } }

    /** What [use] makes of the saved queue (null: there is none to read), on the store's thread. */
    fun <T> read(use: (SavedQueue?) -> T): ListenableFuture<T> =
        background.submit(Callable { use(read()) })

    private fun read(): SavedQueue? = try {
        if (file.exists() && wasSwipedAwaySince(file.lastModified())) forget()
        synchronized(changing) {
            if (file.exists()) SavedQueue.fromJson(file.readText())?.let(::withoutCrashingSong) else null
        }
    } catch (e: IOException) {
        Log.w(TAG, "The saved queue could not be read", e)
        null
    }

    /** Also writes the queue without the song, so the widgets show the song that Play goes on with. */
    private fun withoutCrashingSong(saved: SavedQueue): SavedQueue? {
        if (isTrying || triesFile.length() < TRIES_BEFORE_LEFT_OUT) return saved
        val left = saved.withoutCurrentSong()
        Log.w(
            TAG,
            "The app ended $TRIES_BEFORE_LEFT_OUT times while song ${saved.songIds[saved.currentIndex]} opened: " +
                "left out, ${left?.songIds?.size ?: 0} songs stay",
        )
        if (left == null) {
            forget()
        } else {
            write(left)
            forgetTries()
        }
        return left
    }

    private fun write(queue: SavedQueue) {
        val temporary = File(file.path + TEMPORARY_SUFFIX)
        try {
            temporary.writeText(queue.toJson())
            if (temporary.renameTo(file)) return
            throw IOException("Could not rename $temporary")
        } catch (e: IOException) {
            // A full disk must not stop the music.
            Log.w(TAG, "Queue not saved", e)
            temporary.delete()
        }
        // Not possible: an older queue must not come back instead.
        file.delete()
    }

    companion object {
        private const val TAG = "SavedQueue"
        private const val FILE_NAME = "saved_queue.json"
        private const val TEMPORARY_SUFFIX = ".tmp"
        private const val TRIES_SUFFIX = ".tries"
        private const val TRIES_BEFORE_LEFT_OUT = 2

        @Volatile
        private var shared: SavedQueueStore? = null

        /** One per process: a service that starts after another ended reads what that one wrote. */
        fun inThisProcess(context: Context): SavedQueueStore = shared ?: synchronized(this) {
            shared ?: SavedQueueStore(
                File(context.noBackupFilesDir, FILE_NAME),
                MoreExecutors.listeningDecorator(Executors.newSingleThreadExecutor()),
                context.applicationContext.let { app ->
                    { timeMs ->
                        !PlaybackChoicesStore.inThisProcess(app).choices().isKeepQueueOn &&
                            wasSwipedAwaySince(app, timeMs)
                    }
                },
            ).also { shared = it }
        }
    }
}
