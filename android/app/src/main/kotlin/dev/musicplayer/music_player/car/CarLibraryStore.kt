package dev.musicplayer.music_player.car

import android.content.Context
import android.util.Log
import dev.musicplayer.music_player.playback.CoverVersions
import dev.musicplayer.music_player.playback.KnownSongs
import java.io.File
import java.io.IOException
import java.util.concurrent.CopyOnWriteArraySet

/**
 * The car library snapshot the app last sent, kept in one file so the car can browse while
 * Flutter is not running (also after the phone restarts). Written to a temporary file, then
 * renamed; read once per process. Its songs become [KnownSongs], so the player may play them.
 *
 * File reads and writes block: call [current] and [save] off the main thread.
 */
class CarLibraryStore(
    private val file: File,
    private val knownSongs: KnownSongs,
    private val covers: CoverVersions = CoverVersions.inThisProcess,
) {
    private val listeners = CopyOnWriteArraySet<() -> Unit>()

    @Volatile
    private var cached: CarLibrary? = null

    fun addListener(listener: () -> Unit) {
        listeners.add(listener)
    }

    fun removeListener(listener: () -> Unit) {
        listeners.remove(listener)
    }

    /** The saved snapshot, or [CarLibrary.NOTHING_FROM_APP] when there is none yet. */
    fun current(): CarLibrary = cached ?: synchronized(this) { cached ?: read().also(::use) }

    /**
     * Checks [snapshotJson], saves it with the last list of each smart playlist it has no songs for, and
     * tells the listeners. Throws [IllegalArgumentException] for a bad one.
     */
    fun save(snapshotJson: String) {
        synchronized(this) {
            val completeJson = CarLibrary.withLastLists(snapshotJson, current().smartPlaylists)
            val library = CarLibrary.parse(completeJson)
            file.parentFile?.mkdirs()
            val temporary = File(file.path + TEMPORARY_SUFFIX)
            temporary.writeText(completeJson)
            if (!temporary.renameTo(file)) throw IOException("Could not save the car library to $file")
            use(library)
        }
        listeners.forEach { it() }
    }

    private fun use(library: CarLibrary) {
        library.songs.forEach { song ->
            knownSongs.remember(song.id, song.mediaStoreId)
            song.modifiedSec?.let { covers.remember(song.mediaStoreId, it) }
        }
        cached = library
    }

    private fun read(): CarLibrary {
        if (!file.exists()) return CarLibrary.NOTHING_FROM_APP
        return try {
            CarLibrary.parse(file.readText())
        } catch (e: IllegalArgumentException) {
            // Only save() writes this file, after parsing the same text; a bad file means a bug or
            // an app downgrade. The car shows "open the app" until the app sends a new one.
            Log.e(TAG, "Saved car library could not be read", e)
            CarLibrary.NOTHING_FROM_APP
        }
    }

    companion object {
        private const val TAG = "CarLibraryStore"
        private const val FILE_NAME = "car_library.json"
        private const val TEMPORARY_SUFFIX = ".tmp"

        @Volatile
        private var shared: CarLibraryStore? = null

        /** One store per process: the bridge writes it and the playback service reads it. */
        fun inThisProcess(context: Context): CarLibraryStore =
            shared ?: synchronized(this) {
                shared ?: CarLibraryStore(
                    File(context.applicationContext.filesDir, FILE_NAME),
                    KnownSongs.inThisProcess,
                ).also { shared = it }
            }
    }
}
