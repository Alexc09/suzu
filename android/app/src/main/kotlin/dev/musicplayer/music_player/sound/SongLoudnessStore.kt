package dev.musicplayer.music_player.sound

import android.content.Context
import android.content.SharedPreferences
import java.io.IOException
import java.util.concurrent.CopyOnWriteArrayList

/**
 * Each song's measured loudness (EBU R128 integrated, in LUFS), by MediaStore id. The analysis job
 * writes it as soon as a song is measured, and a restored backup fills it in, so the playback
 * service can level songs also while Flutter is not running. Flutter keeps its own copy in the
 * database (song_analysis), which drives the fill-in passes.
 */
interface SongLoudnessStore {
    /** The song's loudness in LUFS, or null when it was not measured or is silent. */
    fun measuredLufs(mediaStoreId: Long): Double?

    /** Saves a measurement; null (silent song) removes any earlier value. */
    fun saveMeasured(mediaStoreId: Long, lufs: Double?)

    /**
     * Saves many measurements at once (a restored backup), on the disk when it returns; null removes
     * one that is no longer right (a trimmed song). Blocking.
     */
    fun saveAllMeasured(lufsByMediaStoreId: Map<Long, Double?>)

    /**
     * [listener] is called after each save, on the thread that saved, with the song's MediaStore id;
     * null after a save of many songs.
     */
    fun addSaveListener(listener: (mediaStoreId: Long?) -> Unit)

    fun removeSaveListener(listener: (mediaStoreId: Long?) -> Unit)

    companion object {
        @Volatile
        private var instance: SongLoudnessStore? = null

        /** One store per process: the playback service and the analysis worker share it. */
        fun inThisProcess(context: Context): SongLoudnessStore =
            instance ?: synchronized(this) {
                instance ?: PrefsSongLoudnessStore(
                    context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE),
                ).also { instance = it }
            }

        private const val PREFS_NAME = "song_loudness"
    }
}

/** A few thousand floats: SharedPreferences keeps them in memory, so lookups are cheap. */
internal class PrefsSongLoudnessStore(private val prefs: SharedPreferences) : SongLoudnessStore {
    private val saveListeners = CopyOnWriteArrayList<(Long?) -> Unit>()

    override fun measuredLufs(mediaStoreId: Long): Double? {
        val key = mediaStoreId.toString()
        return if (prefs.contains(key)) prefs.getFloat(key, 0f).toDouble() else null
    }

    override fun saveMeasured(mediaStoreId: Long, lufs: Double?) {
        prefs.edit().putMeasured(mediaStoreId, lufs).apply()
        saveListeners.forEach { it(mediaStoreId) }
    }

    private fun SharedPreferences.Editor.putMeasured(mediaStoreId: Long, lufs: Double?): SharedPreferences.Editor {
        val key = mediaStoreId.toString()
        return if (lufs == null) remove(key) else putFloat(key, lufs.toFloat())
    }

    override fun saveAllMeasured(lufsByMediaStoreId: Map<Long, Double?>) {
        val editor = prefs.edit()
        lufsByMediaStoreId.forEach { (id, lufs) -> editor.putMeasured(id, lufs) }
        // The caller marks these songs as measured next, so a write that failed must not pass silently.
        if (!editor.commit()) throw IOException("Could not save the loudness of ${lufsByMediaStoreId.size} songs")
        saveListeners.forEach { it(null) }
    }

    override fun addSaveListener(listener: (Long?) -> Unit) {
        saveListeners.add(listener)
    }

    override fun removeSaveListener(listener: (Long?) -> Unit) {
        saveListeners.remove(listener)
    }
}
