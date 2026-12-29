package dev.musicplayer.music_player.fullbackup

import android.content.ContentResolver
import android.os.Build
import android.provider.MediaStore
import android.provider.MediaStore.MediaColumns
import java.io.File
import java.io.IOException

/** The files on the phone and its cards that could be, or be in the way of, a song of a backup. */
class PhoneSongFiles(private val resolver: ContentResolver) {
    /** Without the files that Android hides from this app. Throws [IOException] when it gives no list. */
    fun read(): List<PresentFile> {
        // Files, not songs: Android's list of songs leaves out some sound files, and a taken name is taken.
        val files = MediaStore.Files.getContentUri(
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) MediaStore.VOLUME_EXTERNAL else "external",
        )
        @Suppress("DEPRECATION") // The successors don't say which card a file is on.
        val columns = arrayOf(MediaColumns.DATA, MediaColumns.SIZE)
        val cursor = try {
            resolver.query(files, columns, null, null, null)
        } catch (e: RuntimeException) {
            throw IOException("The files on the phone can't be listed", e)
        } ?: throw IOException("Android gives no list of the files on the phone")
        return cursor.use {
            buildList {
                while (it.moveToNext()) {
                    val path = it.getString(0) ?: continue
                    if (SongContent.mimeTypeOf(path) == null) continue
                    // Android notes the size late for some files.
                    val sizeBytes = it.getLong(1).takeIf { size -> size > 0 } ?: File(path).length()
                    add(PresentFile(path, sizeBytes))
                }
            }
        }
    }
}
