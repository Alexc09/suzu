package dev.musicplayer.music_player.library

import android.content.ContentResolver
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import dev.musicplayer.music_player.bridge.MusicFolder
import dev.musicplayer.music_player.bridge.SongRecord

/**
 * Reads songs from Android's MediaStore. Needs READ_MEDIA_AUDIO (READ_EXTERNAL_STORAGE up to
 * Android 12); never asks for "All files access". Blocking: call it off the main thread.
 */
class MediaStoreScanner(private val contentResolver: ContentResolver) {

    fun listMusicFolders(): List<MusicFolder> {
        val locations = mutableListOf<AudioFileLocation>()
        query(arrayOf(DATA_COLUMN) + relativePathProjection()) { cursor ->
            val filePath = cursor.getString(cursor.getColumnIndexOrThrow(DATA_COLUMN))
            locations += AudioFileLocation(filePath, relativeFolderOf(cursor, filePath))
        }
        return MusicFolders.group(locations)
    }

    fun scanSongs(pickedFolderPaths: List<String>): List<SongRecord> {
        val songs = mutableListOf<SongRecord>()
        query(songProjection()) { cursor ->
            val filePath = cursor.getString(cursor.getColumnIndexOrThrow(DATA_COLUMN))
            if (MusicFolders.isInPickedFolders(filePath, pickedFolderPaths)) {
                songs += readSong(cursor, filePath)
            }
        }
        return songs
    }

    /** Every song's length by MediaStore id, in one query; 0 when MediaStore has none. */
    fun songLengthsMs(): Map<Long, Long> {
        val lengths = HashMap<Long, Long>()
        query(arrayOf(MediaStore.Audio.Media._ID, MediaStore.Audio.Media.DURATION)) { cursor ->
            lengths[cursor.getLong(0)] = cursor.getLong(1)
        }
        return lengths
    }

    /** Every song's path from the storage root (`Music/K-Pop/song.mp3`) by MediaStore id, in one query. */
    fun songPaths(): Map<Long, String> {
        val paths = HashMap<Long, String>()
        val columns = arrayOf(MediaStore.Audio.Media._ID, DATA_COLUMN, MediaStore.Audio.Media.DISPLAY_NAME)
        query(columns + relativePathProjection()) { cursor ->
            paths[cursor.getLong(0)] = relativeFolderOf(cursor, cursor.getString(1)) + cursor.getString(2)
        }
        return paths
    }

    private fun query(projection: Array<String>, onRow: (Cursor) -> Unit) {
        val cursor = contentResolver.query(
            audioCollection(),
            projection,
            "${MediaStore.Audio.Media.IS_MUSIC} != 0",
            null,
            MediaStore.Audio.Media._ID,
        ) ?: error("MediaStore returned no cursor for the audio collection")
        cursor.use { while (it.moveToNext()) onRow(it) }
    }

    private fun readSong(cursor: Cursor, filePath: String): SongRecord {
        fun string(column: String) = cursor.getString(cursor.getColumnIndexOrThrow(column))
        fun long(column: String) = cursor.getLong(cursor.getColumnIndexOrThrow(column))
        fun optionalString(column: String): String? {
            val index = cursor.getColumnIndex(column)
            return if (index < 0 || cursor.isNull(index)) null else cursor.getString(index)
        }
        val track = long(MediaStore.Audio.Media.TRACK)
        val year = long(MediaStore.Audio.Media.YEAR)
        return SongRecord(
            mediaStoreId = long(MediaStore.Audio.Media._ID),
            path = filePath,
            relativePath = relativeFolderOf(cursor, filePath),
            fileName = string(MediaStore.Audio.Media.DISPLAY_NAME),
            title = string(MediaStore.Audio.Media.TITLE),
            artist = knownOrEmpty(optionalString(MediaStore.Audio.Media.ARTIST)),
            album = knownOrEmpty(optionalString(MediaStore.Audio.Media.ALBUM)),
            albumArtist = knownOrEmpty(optionalString(ALBUM_ARTIST_COLUMN)),
            albumId = long(MediaStore.Audio.Media.ALBUM_ID),
            genre = optionalString(GENRE_COLUMN)?.let(::knownOrEmpty)?.ifEmpty { null },
            // Disc × 1000 + track, kept whole so that the discs of an album stay in order.
            trackNumber = track.takeIf { it % DISC_MULTIPLIER > 0 },
            year = year.takeIf { it > 0 },
            durationMs = long(MediaStore.Audio.Media.DURATION),
            hasNoLength = hasNoLength(cursor),
            sizeBytes = long(MediaStore.Audio.Media.SIZE),
            mimeType = string(MediaStore.Audio.Media.MIME_TYPE),
            dateAddedSec = long(MediaStore.Audio.Media.DATE_ADDED),
            dateModifiedSec = long(MediaStore.Audio.Media.DATE_MODIFIED),
        )
    }

    /**
     * Android's scanner clears the length before it reads a file, and writes 0 when the file it could read
     * gives none (a fragmented M4A without an index). So an empty length means: not read, or not readable.
     * Before Android 10 the scanner wrote 0 in both cases.
     */
    private fun hasNoLength(cursor: Cursor): Boolean {
        val index = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !cursor.isNull(index) && cursor.getLong(index) == 0L
    }

    private fun songProjection(): Array<String> {
        val columns = mutableListOf(
            MediaStore.Audio.Media._ID,
            DATA_COLUMN,
            MediaStore.Audio.Media.DISPLAY_NAME,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.ALBUM,
            MediaStore.Audio.Media.ALBUM_ID,
            MediaStore.Audio.Media.TRACK,
            MediaStore.Audio.Media.YEAR,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.SIZE,
            MediaStore.Audio.Media.MIME_TYPE,
            MediaStore.Audio.Media.DATE_ADDED,
            MediaStore.Audio.Media.DATE_MODIFIED,
        )
        columns += relativePathProjection()
        // Album artist and genre are documented columns only from Android 11.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            columns += ALBUM_ARTIST_COLUMN
            columns += GENRE_COLUMN
        }
        return columns.toTypedArray()
    }

    private fun relativePathProjection(): List<String> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            listOf(MediaStore.MediaColumns.RELATIVE_PATH)
        } else {
            emptyList()
        }

    private fun relativeFolderOf(cursor: Cursor, filePath: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val index = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.RELATIVE_PATH)
            cursor.getString(index)?.let { return it }
        }
        @Suppress("DEPRECATION") // Only used before Android 10, which has no RELATIVE_PATH.
        val storageRoot = Environment.getExternalStorageDirectory().absolutePath + "/"
        return MusicFolders.parentFolder(filePath).removePrefix(storageRoot) + "/"
    }

    private fun audioCollection(): Uri =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL)
        } else {
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        }

    /** MediaStore writes "<unknown>" for missing tags; the app shows an empty field instead. */
    private fun knownOrEmpty(value: String?): String =
        if (value == null || value == MediaStore.UNKNOWN_STRING) "" else value

    private companion object {
        // DATA is deprecated for writing, but still the only absolute path for reading,
        // and the folder filter works on absolute paths.
        @Suppress("DEPRECATION")
        const val DATA_COLUMN = MediaStore.MediaColumns.DATA
        const val ALBUM_ARTIST_COLUMN = "album_artist"
        const val GENRE_COLUMN = "genre"
        const val DISC_MULTIPLIER = 1000L
    }
}
