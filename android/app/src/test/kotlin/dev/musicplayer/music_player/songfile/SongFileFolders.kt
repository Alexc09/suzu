package dev.musicplayer.music_player.songfile

import android.content.ContentProvider
import android.content.ContentUris
import android.content.ContentValues
import android.database.Cursor
import android.database.MatrixCursor
import android.database.sqlite.SQLiteDatabase
import android.net.Uri
import android.os.Bundle
import android.os.ParcelFileDescriptor
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.provider.MediaStore.MediaColumns
import java.io.File
import java.io.FileNotFoundException

/** Runs [onStep] at one of the steps of a save, counted from 1: before and after each call to a folder. */
class Steps {
    private var count = 0
    private var stepToStopAt = 0
    private var onStep: () -> Unit = {}
    var wasReached = false
        private set

    fun stopAt(step: Int, onStep: () -> Unit) {
        count = 0
        wasReached = false
        stepToStopAt = step
        this.onStep = onStep
    }

    fun step() {
        if (++count != stepToStopAt) return
        wasReached = true
        onStep()
    }

    fun <T> around(call: () -> T): T {
        step()
        return call().also { step() }
    }
}

/** What the tests of both folders look at. */
interface TestFolder {
    var steps: Steps

    /** Every file under the name on the storage, also hidden and pending ones. */
    fun filesOnStorage(): Map<String, ByteArray>

    fun addFile(name: String, bytes: ByteArray)
}

/** The first free one of "a.mp3", "a (1).mp3", "a (2).mp3"... as Android makes them. */
private fun freeName(name: String, isTaken: (String) -> Boolean): String {
    val start = name.substringBeforeLast('.')
    val ending = name.substringAfterLast('.')
    return (sequenceOf(name) + generateSequence(1) { it + 1 }.map { "$start ($it).$ending" }).first { !isTaken(it) }
}

/**
 * Stands in for the media store as Android 11 and later work: a pending file is ".pending-<time>-name"
 * on the storage, cut to 255 bytes, and looks for a free name only when it is published.
 */
class FakeMusicStore : ContentProvider(), TestFolder {
    override var steps = Steps()
    private lateinit var folder: File
    private lateinit var rows: SQLiteDatabase
    var lastInsertedPath: String? = null

    override fun onCreate(): Boolean {
        folder = File.createTempFile("music-suzu", "").apply { delete(); mkdirs() }
        rows = SQLiteDatabase.create(null)
        rows.execSQL(
            "CREATE TABLE files (_id INTEGER PRIMARY KEY AUTOINCREMENT, _display_name TEXT, relative_path TEXT, " +
                "is_pending INTEGER, owner_package_name TEXT, name_on_storage TEXT, _size INTEGER, _data TEXT COLLATE NOCASE)",
        )
        return true
    }

    override fun filesOnStorage() = folder.listFiles().orEmpty().associate { it.name to it.readBytes() }

    override fun addFile(name: String, bytes: ByteArray) = addFile(name, bytes, isPending = false, owner = null)

    fun addFile(name: String, bytes: ByteArray, isPending: Boolean, owner: String?) {
        addFileWithoutRow(name, bytes)
        addRow(name, if (isPending) 1 else 0, owner, name)
    }

    /** Android's new list gives the file another id. */
    fun giveNewId(name: String, id: Long) = rows.execSQL("UPDATE files SET _id = $id WHERE name_on_storage = ?", arrayOf(name))

    /** A file of another app that Android does not show to this one. */
    fun addFileWithoutRow(name: String, bytes: ByteArray) = folder.resolve(name).writeBytes(bytes)

    private fun addRow(name: String, isPending: Int, owner: String?, nameOnStorage: String): Long =
        rows.insert(
            "files",
            null,
            ContentValues().apply {
                put("_display_name", name)
                put("relative_path", "Music/Suzu/")
                put("is_pending", isPending)
                put("owner_package_name", owner)
                put("name_on_storage", nameOnStorage)
                put("_data", "/storage/emulated/0/Music/Suzu/$name")
            },
        )

    override fun insert(uri: Uri, values: ContentValues?): Uri = steps.around {
        check(values!!.getAsInteger(MediaColumns.IS_PENDING) == 1) { "A song file must start as pending" }
        lastInsertedPath = values.getAsString(MediaColumns.RELATIVE_PATH)
        val onStorage = pendingNameOf(values.getAsString(MediaColumns.DISPLAY_NAME))
        check(folder.resolve(onStorage).createNewFile())
        ContentUris.withAppendedId(uri, addRow(shownNameOf(onStorage), 1, context!!.packageName, onStorage))
    }

    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?): Int =
        steps.around {
            val id = ContentUris.parseId(uri)
            val oldNames = namesOf(id) ?: return@around 0
            val wanted = values!!.getAsString(MediaColumns.DISPLAY_NAME) ?: oldNames.first
            val isPending = values.getAsInteger(MediaColumns.IS_PENDING) ?: 1
            val onStorage =
                if (isPending == 1) pendingNameOf(wanted) else freeName(wanted) { folder.resolve(it).exists() }
            check(folder.resolve(oldNames.second).renameTo(folder.resolve(onStorage)))
            val changed = ContentValues().apply {
                put("_display_name", if (isPending == 1) shownNameOf(onStorage) else onStorage)
                put("is_pending", isPending)
                put("name_on_storage", onStorage)
            }
            rows.update("files", changed, "_id = $id", null)
        }

    override fun delete(uri: Uri, selection: String?, args: Array<out String>?): Int = steps.around {
        val id = ContentUris.parseId(uri)
        namesOf(id)?.let { folder.resolve(it.second).delete() }
        rows.delete("files", "_id = $id", null)
    }

    /** Pending files show only when asked for, or by their own address. */
    override fun query(
        uri: Uri,
        columns: Array<out String>?,
        selection: String?,
        args: Array<out String>?,
        order: String?,
    ): Cursor = steps.around {
        val id = uri.lastPathSegment!!.toLongOrNull()
        val isPendingShown = id != null || uri.getQueryParameter("includePending") == "1"
        val conditions = listOfNotNull(
            selection?.let { "($it)" },
            id?.let { "_id = $it" },
            "is_pending = 0".takeIf { !isPendingShown },
        )
        rows.query("files", columns, conditions.joinToString(" AND "), args, null, null, order)
    }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor = steps.around {
        val names = namesOf(ContentUris.parseId(uri)) ?: throw FileNotFoundException("No item at $uri")
        ParcelFileDescriptor.open(folder.resolve(names.second), ParcelFileDescriptor.parseMode(mode))
    }

    override fun getType(uri: Uri): String? = null

    /** The name shown and the name on the storage. */
    private fun namesOf(id: Long): Pair<String, String>? =
        rows.rawQuery("SELECT _display_name, name_on_storage FROM files WHERE _id = $id", null)
            .use { if (it.moveToFirst()) it.getString(0) to it.getString(1) else null }

    private fun pendingNameOf(name: String): String {
        var middle = name
        while ((PENDING_PREFIX + middle).toByteArray().size > MAX_NAME_BYTES) {
            val kept = middle.replace("...", "")
            middle = kept.removeRange(kept.length / 2, kept.length / 2 + 1)
                .let { it.take(it.length / 2) + "..." + it.drop(it.length / 2) }
        }
        return PENDING_PREFIX + middle
    }

    private fun shownNameOf(nameOnStorage: String) = nameOnStorage.removePrefix(PENDING_PREFIX)

    private companion object {
        const val PENDING_PREFIX = ".pending-1798000000-"
        const val MAX_NAME_BYTES = 255
    }
}

/** Stands in for Android's own folder app, whose document ids are file names. */
class FakePickedFolder : ContentProvider(), TestFolder {
    override var steps = Steps()
    private lateinit var folder: File

    /** The card is out, or the access was taken back. */
    var isOutOfReach = false
    var canRename = true
    var canDelete = true

    /** A folder app that replaces a file of the same name instead of adding a number. */
    var replacesOnRename = false

    override fun onCreate(): Boolean {
        folder = File.createTempFile("picked", "").apply { delete(); mkdirs() }
        return true
    }

    override fun filesOnStorage() = folder.listFiles().orEmpty().associate { it.name to it.readBytes() }

    override fun addFile(name: String, bytes: ByteArray) = folder.resolve(name).writeBytes(bytes)

    fun deleteForTest(name: String) = folder.resolve(name).delete()

    fun deleteFolder() {
        folder.listFiles().orEmpty().forEach { it.delete() }
        folder.delete()
    }

    private fun fileOf(uri: Uri): File =
        DocumentsContract.getDocumentId(uri).let { if (it == ROOT_ID) folder else folder.resolve(it) }

    /** A missing file gives no cursor; a missing folder can still be listed, as an empty one. */
    override fun query(
        uri: Uri,
        columns: Array<out String>?,
        selection: String?,
        args: Array<out String>?,
        order: String?,
    ): Cursor? = steps.around {
        requireAccess()
        val isList = uri.lastPathSegment == "children"
        val files = if (isList) folder.listFiles().orEmpty().toList() else listOf(fileOf(uri))
        if (files.any { !it.exists() }) return@around null
        MatrixCursor(columns).apply { files.forEach { file -> addRow(columns!!.map { valueOf(file, it) }) } }
    }

    private fun valueOf(file: File, column: String): Any? = when (column) {
        Document.COLUMN_DOCUMENT_ID, Document.COLUMN_DISPLAY_NAME -> file.name
        Document.COLUMN_FLAGS -> if (canRename) Document.FLAG_SUPPORTS_RENAME else 0
        else -> null
    }

    override fun call(method: String, arg: String?, extras: Bundle?): Bundle = steps.around {
        requireAccess()
        @Suppress("DEPRECATION") // The new way needs Android 13.
        val uri = extras!!.getParcelable<Uri>("uri")!!
        // DocumentsContract's hidden method names.
        when (method) {
            "android:createDocument" -> {
                require(folder.isDirectory) { "Parent document isn't a directory" }
                val name = freeNameFor(extras)
                folder.resolve(name).createNewFile()
                addressOf(uri, name)
            }
            "android:renameDocument" -> {
                val wanted = extras.getString(Document.COLUMN_DISPLAY_NAME)!!
                val name = if (replacesOnRename) wanted else freeNameFor(extras)
                check(fileOf(uri).renameTo(folder.resolve(name)))
                addressOf(uri, name)
            }
            "android:deleteDocument" -> {
                check(canDelete) { "Failed to delete" }
                require(fileOf(uri).delete()) { "Missing file for $uri" }
                Bundle()
            }
            else -> error("Unknown call $method")
        }
    }

    private fun freeNameFor(extras: Bundle) =
        freeName(extras.getString(Document.COLUMN_DISPLAY_NAME)!!) { folder.resolve(it).exists() }

    private fun addressOf(uri: Uri, name: String) = Bundle().apply {
        putParcelable("uri", DocumentsContract.buildDocumentUriUsingTree(uri, name))
    }

    private fun requireAccess() {
        if (isOutOfReach) throw SecurityException("Permission Denial")
    }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor = steps.around {
        requireAccess()
        ParcelFileDescriptor.open(fileOf(uri), ParcelFileDescriptor.parseMode(mode))
    }

    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, selection: String?, args: Array<out String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?) = 0

    companion object {
        const val AUTHORITY = "test.songfile.documents"
        const val ROOT_ID = "root"
        val TREE: Uri = DocumentsContract.buildTreeDocumentUri(AUTHORITY, ROOT_ID)
    }
}
