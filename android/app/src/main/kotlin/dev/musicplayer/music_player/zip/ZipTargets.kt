package dev.musicplayer.music_player.zip

import android.content.ContentResolver
import android.content.ContentValues
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.annotation.RequiresApi
import java.io.FileNotFoundException
import java.io.IOException

/** Where a zip goes. Every call blocks. */
interface ZipTarget {
    /** Makes a new, empty file; Android adds a number when [zipName] is taken. */
    fun create(zipName: String): Uri

    /** The zip is whole: shows it to other apps. */
    fun finish(file: Uri)
}

/** The Download folder, through the media store, which needs no permission for the app's own files. */
@RequiresApi(Build.VERSION_CODES.Q)
class DownloadZipTarget(private val resolver: ContentResolver) : ZipTarget {
    /** Pending: other apps don't see the file, and Android deletes it by itself after a week. */
    override fun create(zipName: String): Uri {
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, zipName)
            put(MediaStore.MediaColumns.MIME_TYPE, ZIP_MIME_TYPE)
            put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        return resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: throw IOException("The media store did not create $zipName")
    }

    override fun finish(file: Uri) {
        val values = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
        if (resolver.update(file, values, null, null) != 1) throw IOException("The zip is gone")
    }
}

/** A folder the user picked (before Android 10, where Download needs a permission the app doesn't ask for). */
class PickedFolderZipTarget(private val resolver: ContentResolver, private val treeUri: Uri) : ZipTarget {
    override fun create(zipName: String): Uri {
        val folder = DocumentsContract.buildDocumentUriUsingTree(treeUri, DocumentsContract.getTreeDocumentId(treeUri))
        return DocumentsContract.createDocument(resolver, folder, ZIP_MIME_TYPE, zipName)
            ?: throw IOException("The provider did not create $zipName")
    }

    override fun finish(file: Uri) = Unit
}

private const val ZIP_MIME_TYPE = "application/zip"

/** The files behind the Uris of both targets, and the song files. */
class ZipFiles(private val resolver: ContentResolver) {
    fun openForWriting(file: Uri): ParcelFileDescriptor =
        resolver.openFileDescriptor(file, "w") ?: throw FileNotFoundException("Can't open $file for writing")

    fun nameOf(file: Uri): String? =
        try {
            resolver.query(file, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (e: RuntimeException) {
            // Only for the message; the caller falls back to the name it asked for.
            null
        }

    /** False when the file can't be deleted, or is already gone. */
    fun delete(file: Uri): Boolean =
        try {
            if (file.authority == MediaStore.AUTHORITY) {
                resolver.delete(file, null, null) > 0
            } else {
                DocumentsContract.deleteDocument(resolver, file)
            }
        } catch (e: FileNotFoundException) {
            false
        } catch (e: RuntimeException) {
            // SecurityException or IllegalArgumentException: the folder or its access is gone.
            false
        }
}
