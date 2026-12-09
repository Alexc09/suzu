package dev.musicplayer.music_player.sound

import android.content.Context
import android.content.SharedPreferences
import java.io.IOException

/**
 * Each song's BPM by MediaStore id, so the delay effect keeps the beat also while Flutter is not
 * running. Flutter owns the tempos (the analysis, imported tags and the user's corrections, in its
 * database) and sends them all whenever one changes.
 */
class SongTempoStore(private val prefs: SharedPreferences) {
    fun bpm(mediaStoreId: Long): Double? =
        prefs.getFloat(mediaStoreId.toString(), 0f).takeIf { it > 0f }?.toDouble()

    /** Replaces every tempo; on the disk when it returns. Blocking. */
    fun replaceAll(bpmByMediaStoreId: Map<Long, Double>) {
        val editor = prefs.edit().clear()
        bpmByMediaStoreId.forEach { (id, bpm) -> editor.putFloat(id.toString(), bpm.toFloat()) }
        if (!editor.commit()) throw IOException("Could not save the tempo of ${bpmByMediaStoreId.size} songs")
    }

    companion object {
        private const val PREFS_NAME = "song_tempo"

        // Android gives every caller in the process the same SharedPreferences, so this needs no instance of its own.
        fun of(context: Context) =
            SongTempoStore(context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE))
    }
}
