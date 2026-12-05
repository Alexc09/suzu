package dev.musicplayer.music_player.sound

import android.content.Context
import android.content.SharedPreferences

/**
 * Each song's measured loudness (EBU R128 integrated, in LUFS), by MediaStore id. The analysis job
 * writes it as soon as a song is measured, so the playback service can level songs also while
 * Flutter is not running. Flutter keeps its own copy in the database (song_analysis), which drives
 * the fill-in passes.
 */
interface SongLoudnessStore {
    /** The song's loudness in LUFS, or null when it was not measured or is silent. */
    fun measuredLufs(mediaStoreId: Long): Double?

    /** Saves a measurement; null (silent song) removes any earlier value. */
    fun saveMeasured(mediaStoreId: Long, lufs: Double?)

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
private class PrefsSongLoudnessStore(private val prefs: SharedPreferences) : SongLoudnessStore {
    override fun measuredLufs(mediaStoreId: Long): Double? {
        val key = mediaStoreId.toString()
        return if (prefs.contains(key)) prefs.getFloat(key, 0f).toDouble() else null
    }

    override fun saveMeasured(mediaStoreId: Long, lufs: Double?) {
        val key = mediaStoreId.toString()
        prefs.edit().apply { if (lufs == null) remove(key) else putFloat(key, lufs.toFloat()) }.apply()
    }
}
