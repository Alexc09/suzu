package dev.musicplayer.music_player.lyrics

import android.content.ContentResolver
import android.net.Uri
import android.provider.DocumentsContract
import android.util.Log
import java.io.File
import java.io.IOException

/** One way of reading the `.lrc` file next to a song. */
fun interface LrcFileSource {
    /** The file's bytes, or null when it is missing, unreadable or too big. Blocking. */
    fun readLrcFile(song: SongFileLocation, songPath: String): ByteArray?

    /** The file's text, or null when [readLrcFile] gives nothing or there is no text in it. Blocking. */
    fun readLrcText(song: SongFileLocation, songPath: String): String? = readLrcFile(song, songPath)?.let(LyricsText::decodeFile)
}

/**
 * Reads the `.lrc` file through its path, with the music permission. Android 9 and older let it
 * read every file; Android 10 hides other apps' `.lrc` files; from Android 11 the media store
 * counts `.lrc` as a subtitle file, which the music permission may read (see LyricsBridge).
 */
class DirectLrcFileSource(
    private val folders: LrcFolders<File> = LrcFolders(isKept = false),
    private val filesIn: (folder: File) -> Array<File>? = File::listFiles,
) : LrcFileSource {
    override fun readLrcFile(song: SongFileLocation, songPath: String): ByteArray? {
        val folder = File(songPath).parentFile ?: return null
        val lrcFiles = folders.of(folder.path) { filesIn(folder).orEmpty().filter { SongFileLocation.isLrcFile(it.name) } }
        val lrcFile = lrcFiles.firstOrNull { song.isLrcFileName(it.name) && it.isFile } ?: return null
        if (lrcFile.length() > LyricsText.MAX_LYRICS_BYTES) return null
        return try {
            lrcFile.inputStream().use { LyricsText.readCapped(it, LyricsText.MAX_LYRICS_BYTES) }
        } catch (e: IOException) {
            Log.i(TAG, "Could not read the lyrics file: ${e.javaClass.simpleName}")
            null
        } catch (e: SecurityException) {
            Log.i(TAG, "No access to the lyrics file")
            null
        }
    }

    private companion object {
        const val TAG = "DirectLrcFile"
    }
}

/**
 * Reads the `.lrc` file through a folder the user picked in the system folder picker (Storage
 * Access Framework): any folder this app keeps read access to that holds the song's folder.
 */
class PickedFolderLrcFileSource(
    private val contentResolver: ContentResolver,
    private val folderGrants: LyricsFolderGrants,
    private val folders: LrcFolders<LrcDocument> = LrcFolders(isKept = false),
) : LrcFileSource {
    override fun readLrcFile(song: SongFileLocation, songPath: String): ByteArray? {
        for (treeUri in folderGrants.readableTrees()) {
            val treeDocumentId = DocumentsContract.getTreeDocumentId(treeUri)
            val folderId = song.folderDocumentIdIn(treeDocumentId) ?: continue
            try {
                val lrcFiles = folders.of("$treeUri $folderId") { lrcFilesIn(treeUri, folderId) }
                val lrcFile = lrcFiles.firstOrNull { song.isLrcFileName(it.name) } ?: continue
                if (lrcFile.sizeBytes != null && lrcFile.sizeBytes > LyricsText.MAX_LYRICS_BYTES) return null
                return contentResolver.openInputStream(lrcFile.uri)
                    ?.use { LyricsText.readCapped(it, LyricsText.MAX_LYRICS_BYTES) }
            } catch (e: IOException) {
                Log.i(TAG, "Could not read the lyrics file: ${e.javaClass.simpleName}")
            } catch (e: SecurityException) {
                // The grant was taken back, or the folder no longer exists.
                Log.i(TAG, "No access to a picked folder")
            } catch (e: IllegalArgumentException) {
                // The provider does not know the folder (it was moved or deleted).
                Log.i(TAG, "The song's folder is not in a picked folder")
            }
        }
        return null
    }

    data class LrcDocument(val name: String, val uri: Uri, val sizeBytes: Long?)

    private fun lrcFilesIn(treeUri: Uri, folderDocumentId: String): List<LrcDocument> = buildList {
        val children = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, folderDocumentId)
        val columns = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_SIZE,
        )
        contentResolver.query(children, columns, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val name = cursor.getString(DISPLAY_NAME_COLUMN) ?: continue
                if (!SongFileLocation.isLrcFile(name)) continue
                val sizeBytes = if (cursor.isNull(SIZE_COLUMN)) null else cursor.getLong(SIZE_COLUMN)
                val documentId = cursor.getString(DOCUMENT_ID_COLUMN)
                add(LrcDocument(name, DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId), sizeBytes))
            }
        }
    }

    private companion object {
        const val TAG = "PickedFolderLrcFile"

        // Column positions in the query's `columns` above.
        const val DOCUMENT_ID_COLUMN = 0
        const val DISPLAY_NAME_COLUMN = 1
        const val SIZE_COLUMN = 2
    }
}
