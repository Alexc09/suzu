package dev.musicplayer.music_player.system

import android.content.ContentResolver
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import java.io.File
import java.io.FileDescriptor
import java.io.FileNotFoundException
import java.io.FileOutputStream
import java.io.IOException
import java.io.OutputStream

/** A file directly in a picked folder. [modifiedAtMs] is 0 when the provider does not say. */
data class FolderFile(val name: String, val sizeBytes: Long, val modifiedAtMs: Long)

/** The folder has no file of that name. */
class FolderFileNotFoundException(message: String) : Exception(message)

/** A file is there but could not be read. */
class FolderFileReadFailedException(message: String, cause: Throwable? = null) : Exception(message, cause)

/**
 * Binary files in a folder picked with [ExportFolderPicker], through the Storage Access Framework:
 * the backup folder (backups, and files other features keep there). Blocking: call it off the main
 * thread. [hasWriteAccess] says whether the app still holds write access to a tree; tests pass
 * their own, because the real check reads the persisted grants. [syncToDisk] waits until a file's
 * bytes are on the disk. [copies] makes the copies Flutter reads.
 */
class BackupFolderFiles(
    private val resolver: ContentResolver,
    private val copies: PickedFileCopies,
    private val syncToDisk: (FileDescriptor) -> Unit = Os::fsync,
    private val hasWriteAccess: (Uri) -> Boolean = { treeUri ->
        resolver.persistedUriPermissions.any { it.uri == treeUri && it.isWritePermission }
    },
) {

    /**
     * Writes [bytes] as [fileName] (already sanitised), replacing a file of that name. A new file that
     * could not be written to its end is deleted, so it never counts as a backup.
     */
    fun write(treeUri: Uri, fileName: String, bytes: ByteArray): String =
        write(treeUri, fileName) { it.write(bytes) }

    /** As the other [write], with the bytes of [source], which are never all in memory. */
    fun write(treeUri: Uri, fileName: String, source: File): String =
        write(treeUri, fileName) { out -> source.inputStream().use { it.copyTo(out) } }

    private fun write(treeUri: Uri, fileName: String, writeInto: (OutputStream) -> Unit): String {
        if (!hasWriteAccess(treeUri)) {
            throw ExportFolderUnavailableException("This app no longer has access to the backup folder")
        }
        val existing = listedOrUnavailable(treeUri).firstOrNull { it.name == fileName }
        var halfFile: Uri? = null
        try {
            val target = existing?.uri ?: createFile(treeUri, fileName).also { halfFile = it }
            // "wt" truncates, so a shorter file leaves no tail of the old one.
            val stream = resolver.openOutputStream(target, TRUNCATE_WRITE_MODE)
                ?: throw FileNotFoundException("Can't open $fileName for writing")
            stream.use {
                writeInto(it)
                it.flush()
                sync(it)
            }
            halfFile = null
            return displayNameOf(target) ?: fileName
        } catch (e: IOException) {
            throw ExportWriteFailedException("Could not write $fileName: ${e.message}", emptyList(), e)
        } catch (e: RuntimeException) {
            throw ExportWriteFailedException("Could not write $fileName: ${e.message}", emptyList(), e)
        } finally {
            halfFile?.let(::deleteHalf)
        }
    }

    /**
     * Songs are changed right after their tag backup, which must outlive a phone that dies then.
     * A provider that can't sync (a cloud folder gives a pipe) is left to save the file by itself.
     */
    private fun sync(stream: OutputStream) {
        val descriptor = (stream as? FileOutputStream)?.fd ?: return
        try {
            syncToDisk(descriptor)
        } catch (e: ErrnoException) {
            if (e.errno in NOT_ON_DISK_ERRORS) throw IOException("The file did not get to the disk", e)
        }
    }

    private fun deleteHalf(file: Uri) {
        try {
            DocumentsContract.deleteDocument(resolver, file)
        } catch (e: IOException) {
            // The folder is gone too (a card taken out); the failed write is what the user is told.
        } catch (e: RuntimeException) {
            // As above.
        }
    }

    fun list(treeUri: Uri): List<FolderFile> =
        listedOrUnavailable(treeUri).map { FolderFile(it.name, it.sizeBytes, it.modifiedAtMs) }

    /** A copy of the file in the app's cache, or null when it holds more than [maxBytes]. */
    fun copy(treeUri: Uri, fileName: String, maxBytes: Long): File? {
        val file = listedOrUnavailable(treeUri).firstOrNull { it.name == fileName }
            ?: throw FolderFileNotFoundException("$fileName is not in the backup folder")
        return try {
            copies.copy(file.uri, maxBytes)
        } catch (e: PickedFileUnreadableException) {
            throw FolderFileReadFailedException("Could not read $fileName: ${e.message}", e)
        }
    }

    /** The content address of the file, or null when the folder has none of that name. */
    fun addressOf(treeUri: Uri, fileName: String): Uri? = listedOrUnavailable(treeUri).firstOrNull { it.name == fileName }?.uri

    fun delete(treeUri: Uri, fileName: String) {
        val file = listedOrUnavailable(treeUri).firstOrNull { it.name == fileName } ?: return
        try {
            DocumentsContract.deleteDocument(resolver, file.uri)
        } catch (e: IOException) {
            throw ExportWriteFailedException("Could not delete $fileName: ${e.message}", emptyList(), e)
        } catch (e: RuntimeException) {
            throw ExportWriteFailedException("Could not delete $fileName: ${e.message}", emptyList(), e)
        }
    }

    private class ListedFile(val uri: Uri, val name: String, val sizeBytes: Long, val modifiedAtMs: Long)

    private fun listedOrUnavailable(treeUri: Uri): List<ListedFile> =
        try {
            listed(treeUri)
        } catch (e: RuntimeException) {
            // SecurityException, IllegalArgumentException or IllegalStateException from a provider
            // whose folder was deleted or moved, or whose grant was taken back.
            throw ExportFolderUnavailableException("The backup folder can't be read: ${e.message}", e)
        }

    private fun listed(treeUri: Uri): List<ListedFile> {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            treeUri,
            DocumentsContract.getTreeDocumentId(treeUri),
        )
        val columns = arrayOf(
            Document.COLUMN_DOCUMENT_ID,
            Document.COLUMN_DISPLAY_NAME,
            Document.COLUMN_MIME_TYPE,
            Document.COLUMN_SIZE,
            Document.COLUMN_LAST_MODIFIED,
        )
        val cursor = resolver.query(childrenUri, columns, null, null, null)
            ?: throw ExportFolderUnavailableException("The backup folder can't be listed")
        return cursor.use {
            buildList {
                while (it.moveToNext()) {
                    val name = it.getString(1) ?: continue
                    if (it.getString(2) == Document.MIME_TYPE_DIR) continue
                    add(
                        ListedFile(
                            uri = DocumentsContract.buildDocumentUriUsingTree(treeUri, it.getString(0)),
                            name = name,
                            sizeBytes = if (it.isNull(3)) 0 else it.getLong(3),
                            modifiedAtMs = if (it.isNull(4)) 0 else it.getLong(4),
                        ),
                    )
                }
            }
        }
    }

    private fun createFile(treeUri: Uri, fileName: String): Uri {
        val folderUri = DocumentsContract.buildDocumentUriUsingTree(
            treeUri,
            DocumentsContract.getTreeDocumentId(treeUri),
        )
        return DocumentsContract.createDocument(
            resolver,
            folderUri,
            ExportFolderWriter.mimeTypeOf(fileName),
            fileName,
        ) ?: throw IOException("The provider did not create $fileName")
    }

    private fun displayNameOf(documentUri: Uri): String? =
        try {
            resolver.query(documentUri, arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (e: RuntimeException) {
            // Only used for a nicer name; the caller falls back to the name it asked for.
            null
        }

    private companion object {
        const val TRUNCATE_WRITE_MODE = "wt"

        /** The bytes are lost, unlike the errors of a provider that has no sync. */
        val NOT_ON_DISK_ERRORS = setOf(OsConstants.EIO, OsConstants.ENOSPC, OsConstants.EDQUOT)
    }
}
