package dev.musicplayer.music_player.songwrite

import android.content.ContentResolver
import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import java.io.File
import java.io.IOException

/** Puts a song that could not be written back where the user finds it. */
fun interface RescuedSongs {
    /** A checked copy of [original]; returns its place ("Music/Rescued songs/Song.mp3"), or null. */
    fun save(original: File, displayName: String, sum: FileSum): String?
}

/** `Music/Rescued songs/`, through the media store, which needs no permission from Android 10 on. */
class MediaStoreRescuedSongs(private val resolver: ContentResolver) : RescuedSongs {
    override fun save(original: File, displayName: String, sum: FileSum): String? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) insert(original, displayName, sum) else null

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun insert(original: File, displayName: String, sum: FileSum): String? {
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
            put(MediaStore.MediaColumns.RELATIVE_PATH, FOLDER)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
            // By its name alone Android takes an .mp4 for a video, which may not lie in Music.
            if (displayName.endsWith(".mp4", ignoreCase = true)) put(MediaStore.MediaColumns.MIME_TYPE, "audio/mp4")
        }
        // Every insert makes a new file: Android adds a number when the name is taken.
        val uri = try {
            resolver.insert(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, values) ?: return null
        } catch (e: RuntimeException) {
            // IllegalArgumentException or IllegalStateException: no such storage, or a name it refuses.
            return null
        }
        var isSaved = false
        try {
            val descriptor = resolver.openFileDescriptor(uri, "w") ?: return null
            ParcelFileDescriptor.AutoCloseOutputStream(descriptor).use { out ->
                original.inputStream().use { it.copyTo(out) }
                out.fd.sync()
            }
            if (FileSum.of(resolver.openInputStream(uri) ?: return null) != sum) return null
            val shown = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
            if (resolver.update(uri, shown, null, null) != 1) return null
            isSaved = true
            val columns = arrayOf(MediaStore.MediaColumns.RELATIVE_PATH, MediaStore.MediaColumns.DISPLAY_NAME)
            return resolver.query(uri, columns, null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) + it.getString(1) else null }
                ?: (FOLDER + displayName)
        } catch (e: IOException) {
            return null
        } catch (e: RuntimeException) {
            return if (isSaved) FOLDER + displayName else null
        } finally {
            if (!isSaved) deleteHalf(uri)
        }
    }

    private fun deleteHalf(uri: android.net.Uri) {
        try {
            resolver.delete(uri, null, null)
        } catch (e: RuntimeException) {
            // Still pending, so nobody sees it and Android deletes it after a week.
        }
    }

    private companion object {
        val FOLDER = "${Environment.DIRECTORY_MUSIC}/Rescued songs/"
    }
}
