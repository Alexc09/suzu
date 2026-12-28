package dev.musicplayer.music_player.songfile

import android.content.ContentResolver
import android.content.ContentValues
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.annotation.RequiresApi
import dev.musicplayer.music_player.system.ExportFolderWriter
import java.io.FileNotFoundException
import java.io.IOException
import java.text.Normalizer
import java.util.Locale

/** What became of a half file that was looked for. */
enum class HalfFile { REMOVED, NOT_THERE, UNREACHABLE }

/**
 * The folder a song file goes to. A file is made under a temporary name that no other file can
 * have, and gets its own name once it is whole. So a half file never shows under the song's name,
 * and one that is left behind is known for certain by its name. Every call blocks.
 */
interface SongFileTarget {
    /** The names of all files there; none for a folder that is not made yet. */
    fun names(): List<String>

    /** Makes a new, empty file. [temporaryName] comes from [UnfinishedSongFile]. */
    fun create(temporaryName: String): Uri

    /**
     * The file is whole: gives it its name and shows it to other apps. Returns its address from now
     * on. Android may add a number to the name, so ask [nameOf] afterwards.
     */
    fun publish(file: Uri, fileName: String): Uri

    fun nameOf(file: Uri): String?

    /** False when the file can't be deleted, or is already gone. */
    fun delete(file: Uri): Boolean

    /** Deletes the file made as [temporaryName], if it never got its own name. */
    fun removeHalfFile(temporaryName: String): HalfFile

    /** False when the folder is gone, or the app may no longer use it. */
    fun isAvailable(): Boolean
}

/** Finds the way to write for a folder: a picked one, or null for Music/Suzu. */
class SongFileTargets(private val resolver: ContentResolver, private val packageName: String) {
    /** Null for Music/Suzu before Android 10, which needs a permission the app doesn't ask for. */
    fun of(treeUri: Uri?): SongFileTarget? = when {
        treeUri != null -> PickedFolderSongFileTarget(resolver, treeUri)
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q -> MusicFolderSongFileTarget(resolver, packageName)
        else -> null
    }
}

/**
 * Whether both names are one file for Android's storage, which ignores upper and lower case and the
 * two ways to write a letter with an accent.
 */
internal fun isSameFileName(one: String, other: String): Boolean =
    comparableFileName(one) == comparableFileName(other)

/** The same text for all names, or paths, that are one file by [isSameFileName]. */
internal fun comparableFileName(name: String): String = Normalizer.normalize(name, Normalizer.Form.NFC).lowercase(Locale.ROOT)

/** Music/Suzu, through the media store, which needs no permission for the app's own files. */
@RequiresApi(Build.VERSION_CODES.Q)
class MusicFolderSongFileTarget(
    private val resolver: ContentResolver,
    private val packageName: String,
) : SongFileTarget {
    private val songs = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)

    /** Without the files of other apps that Android hides from this one. */
    override fun names(): List<String> =
        try {
            // LIKE, as the folder may have been made with other capital letters.
            resolver.query(
                MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY),
                arrayOf(MediaStore.MediaColumns.DISPLAY_NAME),
                "${MediaStore.MediaColumns.RELATIVE_PATH} LIKE ?",
                arrayOf("$MUSIC_SUZU/"),
                null,
            )?.use { it.strings() } ?: throw unreadable(null)
        } catch (e: RuntimeException) {
            throw unreadable(e)
        }

    /** Pending: other apps don't see the file, and Android deletes it by itself after a week. */
    override fun create(temporaryName: String): Uri {
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, temporaryName)
            put(MediaStore.MediaColumns.MIME_TYPE, ExportFolderWriter.mimeTypeOf(temporaryName))
            put(MediaStore.MediaColumns.RELATIVE_PATH, MUSIC_SUZU)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        return resolver.insert(songs, values) ?: throw IOException("The media store did not create a file")
    }

    /**
     * Name and state in one step: a pending file has a longer name on the storage, so Android would
     * shorten a long name that is given while the file is pending.
     */
    override fun publish(file: Uri, fileName: String): Uri {
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
            put(MediaStore.MediaColumns.IS_PENDING, 0)
        }
        if (resolver.update(file, values, null, null) != 1) throw IOException("The song file is gone")
        return file
    }

    override fun nameOf(file: Uri): String? = resolver.displayNameOf(file)

    override fun delete(file: Uri): Boolean =
        try {
            resolver.delete(file, null, null) > 0
        } catch (e: RuntimeException) {
            // The storage is not there; the caller keeps the note of the file.
            false
        }

    /** Only a pending file of this app: never one that other apps can see. */
    override fun removeHalfFile(temporaryName: String): HalfFile =
        try {
            @Suppress("DEPRECATION") // Its successor needs Android 11.
            val withPending = MediaStore.setIncludePending(songs)
            val ids = resolver.query(
                withPending,
                arrayOf(MediaStore.MediaColumns._ID),
                "${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND ${MediaStore.MediaColumns.IS_PENDING} = 1" +
                    " AND ${MediaStore.MediaColumns.OWNER_PACKAGE_NAME} = ?",
                arrayOf(temporaryName, packageName),
                null,
            )?.use { it.strings() }
            when {
                ids == null -> HalfFile.UNREACHABLE
                ids.isEmpty() -> HalfFile.NOT_THERE
                ids.map { delete(Uri.withAppendedPath(songs, it)) }.all { it } -> HalfFile.REMOVED
                else -> HalfFile.UNREACHABLE
            }
        } catch (e: RuntimeException) {
            HalfFile.UNREACHABLE
        }

    /** Android makes the folder when it is missing. */
    override fun isAvailable() = true

    private fun unreadable(cause: Exception?) =
        SongFileFailedException(SongFileProblem.WRITE_FAILED, "Music/Suzu can't be listed", cause)

    private companion object {
        val MUSIC_SUZU = "${Environment.DIRECTORY_MUSIC}/Suzu"
    }
}

/**
 * A folder from the folder picker. It has no hidden state for a file that is not whole yet, so the
 * temporary name starts with a dot: file managers and music apps leave such files out.
 */
class PickedFolderSongFileTarget(
    private val resolver: ContentResolver,
    private val treeUri: Uri,
) : SongFileTarget {
    private class Child(val id: String, val name: String)

    override fun names(): List<String> = children().map { it.name }

    /** Every failure here means that this folder can't be used. */
    override fun create(temporaryName: String): Uri {
        val file = try {
            DocumentsContract.createDocument(
                resolver,
                folder(),
                ExportFolderWriter.mimeTypeOf(temporaryName),
                HIDDEN_PREFIX + temporaryName,
            )
        } catch (e: IOException) {
            throw unavailable("The folder takes no new file", e)
        } catch (e: RuntimeException) {
            throw unavailable("The folder takes no new file", e)
        } ?: throw unavailable("The folder takes no new file", null)
        if (!canRename(file)) {
            delete(file)
            throw unavailable("Files in this folder can't get another name", null)
        }
        return file
    }

    override fun publish(file: Uri, fileName: String): Uri =
        DocumentsContract.renameDocument(resolver, file, fileName)
            ?: throw IOException("The folder did not give the song file its name")

    override fun nameOf(file: Uri): String? = resolver.displayNameOf(file)

    override fun delete(file: Uri): Boolean =
        try {
            DocumentsContract.deleteDocument(resolver, file)
        } catch (e: FileNotFoundException) {
            false
        } catch (e: RuntimeException) {
            // The folder or its access is gone; the caller keeps the note of the file.
            false
        }

    override fun removeHalfFile(temporaryName: String): HalfFile {
        val children = try {
            children()
        } catch (e: SongFileFailedException) {
            return HalfFile.UNREACHABLE
        }
        // Without the ending: some folders add or change it.
        val start = HIDDEN_PREFIX + temporaryName.substringBeforeLast('.')
        val halfFiles = children.filter { it.name.startsWith(start) }
        if (halfFiles.isEmpty()) return HalfFile.NOT_THERE
        val areDeleted = halfFiles.map { delete(DocumentsContract.buildDocumentUriUsingTree(treeUri, it.id)) }
        return if (areDeleted.all { it }) HalfFile.REMOVED else HalfFile.UNREACHABLE
    }

    /** A folder that was deleted can still be listed, as an empty one, so this asks for the folder. */
    override fun isAvailable(): Boolean = nameOf(folder()) != null

    private fun folder(): Uri =
        DocumentsContract.buildDocumentUriUsingTree(treeUri, DocumentsContract.getTreeDocumentId(treeUri))

    /** Folders too: their names are taken as well. */
    private fun children(): List<Child> {
        if (!isAvailable()) throw unavailable("The folder is gone", null)
        val childrenUri =
            DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, DocumentsContract.getTreeDocumentId(treeUri))
        val columns = arrayOf(Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME)
        return try {
            resolver.query(childrenUri, columns, null, null, null)?.use {
                buildList { while (it.moveToNext()) add(Child(it.getString(0), it.getString(1).orEmpty())) }
            }
        } catch (e: RuntimeException) {
            throw unavailable("The folder can't be listed", e)
        } ?: throw unavailable("The folder can't be listed", null)
    }

    private fun canRename(file: Uri): Boolean =
        try {
            resolver.query(file, arrayOf(Document.COLUMN_FLAGS), null, null, null)
                ?.use { it.moveToFirst() && it.getInt(0) and Document.FLAG_SUPPORTS_RENAME != 0 } ?: false
        } catch (e: RuntimeException) {
            false
        }

    private fun unavailable(message: String, cause: Exception?) =
        SongFileFailedException(SongFileProblem.FOLDER_UNAVAILABLE, message, cause)

    private companion object {
        const val HIDDEN_PREFIX = "."
    }
}

/** The first column of every row. */
private fun Cursor.strings(): List<String> = buildList { while (moveToNext()) getString(0)?.let(::add) }

private fun ContentResolver.displayNameOf(file: Uri): String? =
    try {
        query(file, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
    } catch (e: RuntimeException) {
        // The file or its folder is gone, which null says.
        null
    }
