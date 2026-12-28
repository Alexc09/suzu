package dev.musicplayer.music_player.fullbackup

import android.content.ContentResolver
import android.content.ContentValues
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import android.provider.MediaStore.MediaColumns
import androidx.annotation.RequiresApi
import dev.musicplayer.music_player.songfile.HalfFile
import dev.musicplayer.music_player.songfile.comparableFileName
import java.io.FileNotFoundException
import java.io.IOException

/**
 * Puts one song at a time into the phone's own storage, through Android's media store. It only ever makes new files.
 * A file is pending, which other apps don't see, and has a temporary name until it is whole. Every call blocks.
 */
@RequiresApi(Build.VERSION_CODES.Q)
class RestoredSongTarget(private val resolver: ContentResolver, private val packageName: String) {
    private val songs = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
    private val downloads = MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)

    /** Makes a new, empty file in the folder of [place]. [temporaryName] comes from [SongRestoreNotes.begin]. */
    fun create(place: SongPlace.Add, temporaryName: String): Uri {
        val values = ContentValues().apply {
            put(MediaColumns.DISPLAY_NAME, temporaryName)
            put(MediaColumns.MIME_TYPE, SongContent.mimeTypeOf(place.fileName))
            put(MediaColumns.RELATIVE_PATH, place.relativePath)
            put(MediaColumns.IS_PENDING, 1)
        }
        return resolver.insert(if (place.isDownload) downloads else songs, values)
            ?: throw IOException("The media store did not create a file")
    }

    /** For a [file] that [create] made. */
    fun open(file: Uri): ParcelFileDescriptor =
        resolver.openFileDescriptor(file, "w") ?: throw FileNotFoundException("Can't open the new song for writing")

    /**
     * The file is whole: gives it its name and shows it to other apps. Returns its path. Null when a file that is hidden
     * from the app has the name: Android then adds a number, and the new file is deleted again.
     *
     * Throws when the file did not get its name, or when nobody can say which one it got. In the second case it stays:
     * it is a whole song.
     */
    fun publish(file: Uri, place: SongPlace.Add): String? {
        val values = ContentValues().apply {
            // In one step: Android would shorten a long name that is given while the file is pending.
            put(MediaColumns.DISPLAY_NAME, place.fileName)
            put(MediaColumns.IS_PENDING, 0)
        }
        try {
            if (resolver.update(file, values, null, null) != 1) throw IOException("The new song is gone")
        } catch (e: Exception) {
            // Some versions name the file and then fail at something else.
            if (stateOf(file)?.isPending != false) throw e
        }
        val path = (stateOf(file) ?: stateOf(file))?.path ?: throw IOException("Android doesn't say where the new song is")
        if (!isNumbered(path.substringAfterLast(ZipNameRules.SEPARATOR), place.fileName)) return path
        // Made a moment ago by this call, and nobody asked for it under this name.
        if (!delete(file)) delete(file)
        return null
    }

    private class State(val path: String?, val isPending: Boolean)

    private fun stateOf(file: Uri): State? =
        try {
            @Suppress("DEPRECATION") // The name alone would not say the folder that Android chose.
            resolver.query(file, arrayOf(MediaColumns.DATA, MediaColumns.IS_PENDING), null, null, null)
                ?.use { if (it.moveToFirst()) State(it.getString(0), it.getInt(1) != 0) else null }
        } catch (e: RuntimeException) {
            null
        }

    private fun delete(file: Uri): Boolean =
        try {
            resolver.delete(file, null, null) > 0
        } catch (e: RuntimeException) {
            false
        }

    /** Deletes the file made as [temporaryName], if it is still pending and the app's own. Never one that has its name. */
    fun removeHalfFile(temporaryName: String): HalfFile {
        val results = listOf(songs, downloads).map { removeHalfFile(it, temporaryName) }
        return when {
            HalfFile.UNREACHABLE in results -> HalfFile.UNREACHABLE
            HalfFile.REMOVED in results -> HalfFile.REMOVED
            else -> HalfFile.NOT_THERE
        }
    }

    private fun removeHalfFile(collection: Uri, temporaryName: String): HalfFile =
        try {
            @Suppress("DEPRECATION") // Its successor needs Android 11.
            val withPending = MediaStore.setIncludePending(collection)
            // Without the ending, to which Android may have added another one.
            val ids = resolver.query(
                withPending,
                arrayOf(MediaColumns._ID),
                "${MediaColumns.DISPLAY_NAME} LIKE ? AND ${MediaColumns.IS_PENDING} = 1 AND ${MediaColumns.OWNER_PACKAGE_NAME} = ?",
                arrayOf(temporaryName.substringBeforeLast('.') + ".%", packageName),
                null,
            )?.use { it.ids() }
            when {
                ids == null -> HalfFile.UNREACHABLE
                ids.isEmpty() -> HalfFile.NOT_THERE
                ids.map { delete(Uri.withAppendedPath(collection, it)) }.all { it } -> HalfFile.REMOVED
                else -> HalfFile.UNREACHABLE
            }
        } catch (e: RuntimeException) {
            HalfFile.UNREACHABLE
        }

    private fun Cursor.ids(): List<String> = buildList { while (moveToNext()) add(getString(0)) }

    companion object {
        private val NUMBER_AT_END = Regex(""" \(\d+\)$""")

        /** Whether Android gave the name [actual] because [wanted] was taken. Other changes, as of a character, are fine. */
        internal fun isNumbered(actual: String, wanted: String): Boolean =
            comparableFileName(actual) != comparableFileName(wanted) && NUMBER_AT_END.containsMatchIn(actual.substringBeforeLast('.'))
    }
}
