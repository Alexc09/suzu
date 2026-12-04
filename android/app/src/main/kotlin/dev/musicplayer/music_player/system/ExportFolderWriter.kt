package dev.musicplayer.music_player.system

import android.content.ContentResolver
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.webkit.MimeTypeMap
import java.io.FileNotFoundException
import java.io.IOException

/** A text file to write, with a name already passed through [ExportFileNames]. */
data class NamedText(val fileName: String, val utf8Text: String)

/** A picked folder as the bridge reports it. */
data class PickedFolder(
    val treeUri: Uri,
    val storageRoot: String?,
    val relativePath: String?,
    val label: String,
)

/**
 * Reads and writes a folder picked with [ExportFolderPicker], through the Storage Access
 * Framework. Blocking: call it off the main thread.
 */
class ExportFolderWriter(private val resolver: ContentResolver) {

    fun describe(treeUri: Uri): PickedFolder {
        val treeDocumentId = DocumentsContract.getTreeDocumentId(treeUri)
        val location = ExportFolderPaths.locationOf(treeUri.authority, treeDocumentId)
        val displayName = displayNameOf(DocumentsContract.buildDocumentUriUsingTree(treeUri, treeDocumentId))
        return PickedFolder(
            treeUri = treeUri,
            storageRoot = location.storageRoot,
            relativePath = location.relativePath,
            label = displayName ?: ExportFolderPaths.fallbackLabel(location, treeDocumentId),
        )
    }

    /**
     * Writes every file into the folder, replacing a file of the same name (rather than letting
     * the provider add " (1)"). Returns the names the files were written under, in order.
     */
    fun save(treeUri: Uri, files: List<NamedText>): List<String> {
        requireWriteAccess(treeUri)
        val folderUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, DocumentsContract.getTreeDocumentId(treeUri))
        val existing = try {
            existingFileUris(treeUri)
        } catch (e: RuntimeException) {
            // SecurityException, IllegalArgumentException or IllegalStateException from a provider
            // whose folder was deleted or moved.
            throw ExportFolderUnavailableException("The export folder can't be read: ${e.message}", e)
        }
        val savedFileNames = mutableListOf<String>()
        for (file in files) {
            try {
                val target = existing[file.fileName] ?: createFile(folderUri, file.fileName)
                writeText(target, file.utf8Text)
                savedFileNames += displayNameOf(target) ?: file.fileName
            } catch (e: IOException) {
                throw writeFailed(file, savedFileNames, e)
            } catch (e: RuntimeException) {
                throw writeFailed(file, savedFileNames, e)
            }
        }
        return savedFileNames
    }

    private fun requireWriteAccess(treeUri: Uri) {
        val hasWriteAccess = resolver.persistedUriPermissions.any { it.uri == treeUri && it.isWritePermission }
        if (!hasWriteAccess) {
            throw ExportFolderUnavailableException("This app no longer has access to the export folder")
        }
    }

    /** Files (not folders) directly in the tree's top folder, by name. */
    private fun existingFileUris(treeUri: Uri): Map<String, Uri> {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
            treeUri,
            DocumentsContract.getTreeDocumentId(treeUri),
        )
        val columns = arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME, Document.COLUMN_MIME_TYPE)
        val cursor = resolver.query(childrenUri, columns, null, null, null)
            ?: throw ExportFolderUnavailableException("The export folder can't be listed")
        return cursor.use {
            buildMap {
                while (it.moveToNext()) {
                    if (it.getString(2) == Document.MIME_TYPE_DIR) continue
                    put(it.getString(1), DocumentsContract.buildDocumentUriUsingTree(treeUri, it.getString(0)))
                }
            }
        }
    }

    private fun createFile(folderUri: Uri, fileName: String): Uri =
        DocumentsContract.createDocument(resolver, folderUri, mimeTypeOf(fileName), fileName)
            ?: throw IOException("The provider did not create $fileName")

    private fun writeText(target: Uri, utf8Text: String) {
        // "wt" truncates, so a shorter new export leaves no tail of the old file.
        val stream = resolver.openOutputStream(target, TRUNCATE_WRITE_MODE)
            ?: throw FileNotFoundException("Can't open $target for writing")
        stream.use { it.write(utf8Text.toByteArray(Charsets.UTF_8)) }
    }

    private fun displayNameOf(documentUri: Uri): String? =
        try {
            resolver.query(documentUri, arrayOf(Document.COLUMN_DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (e: RuntimeException) {
            // Only used for a nicer name; the caller falls back to the name it asked for.
            null
        }

    private fun writeFailed(file: NamedText, savedFileNames: List<String>, cause: Exception) =
        ExportWriteFailedException("Could not write ${file.fileName}: ${cause.message}", savedFileNames.toList(), cause)

    companion object {
        private const val TRUNCATE_WRITE_MODE = "wt"
        private const val UNKNOWN_MIME_TYPE = "application/octet-stream"

        /**
         * The type the provider expects for this extension. With any other type the provider
         * would add that type's extension ("list.m3u" saved as text/plain becomes "list.m3u.txt").
         */
        fun mimeTypeOf(fileName: String): String {
            val extension = fileName.substringAfterLast('.', missingDelimiterValue = "").lowercase()
            return MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension) ?: UNKNOWN_MIME_TYPE
        }
    }
}
