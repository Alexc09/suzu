package dev.musicplayer.music_player.fullbackup

import android.content.ContentProvider
import android.content.ContentUris
import android.content.ContentValues
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.MediaStore.MediaColumns
import dev.musicplayer.music_player.songfile.Steps
import dev.musicplayer.music_player.songfile.comparableFileName
import java.io.File
import java.io.FileNotFoundException

/**
 * Stands in for the media store with the limits of the real one: which folders and types a list takes, nothing written
 * over ("name (1)"), pending files hidden, files of other apps not to be written, renamed or deleted by this one.
 */
internal class FakePhoneStorage : ContentProvider() {
    var steps = Steps()

    /** What writing by this app did to a file that was there before; must stay empty. */
    val touchedOthers = ArrayList<String>()
    var onInsert: (temporaryName: String) -> Unit = {}
    var addsEndingFor: String? = null

    /** 30 is Android 11, 36 is Android 16. */
    var androidVersion = 36
    private lateinit var bytesFolder: File
    private lateinit var rows: SQLiteDatabase

    override fun onCreate(): Boolean {
        bytesFolder = File.createTempFile("phone", "").apply { delete(); mkdirs() }
        rows = SQLiteDatabase.create(null)
        rows.execSQL(
            "CREATE TABLE files (_id INTEGER PRIMARY KEY AUTOINCREMENT, _data TEXT, _display_name TEXT, relative_path TEXT, " +
                "is_pending INTEGER, owner_package_name TEXT, _size INTEGER, is_hidden INTEGER DEFAULT 0, mime_type TEXT)",
        )
        return true
    }

    /** What the app sees of a path without the media store. */
    fun isShown(path: String): Boolean =
        rows.rawQuery("SELECT _data FROM files WHERE is_hidden = 0 AND is_pending = 0", null)
            .use { buildList { while (it.moveToNext()) add(comparableFileName(it.getString(0))) } }.contains(comparableFileName(path))

    /** Every file by its path, pending ones too (as `.pending-name`). */
    fun everything(): Map<String, ByteArray> =
        rows.rawQuery("SELECT _id, _data, is_pending FROM files", null).use {
            buildMap {
                while (it.moveToNext()) {
                    val path = it.getString(1)
                    val shown = if (it.getInt(2) == 1) path.replaceAfterLast('/', ".pending-" + path.substringAfterLast('/')) else path
                    put(shown, bytesOf(it.getLong(0)).readBytes())
                }
            }
        }

    /** A file of the user, not made by this app. [isHidden]: Android does not show it to the app. */
    fun addFile(path: String, bytes: ByteArray, isHidden: Boolean = false, isPending: Boolean = false, owner: String? = null) {
        val values = ContentValues().apply {
            put("_data", path)
            put("_display_name", path.substringAfterLast('/'))
            put("relative_path", path.removePrefix("$ROOT/").substringBeforeLast('/') + "/")
            put("is_pending", if (isPending) 1 else 0)
            put("owner_package_name", owner)
            put("_size", bytes.size)
            put("is_hidden", if (isHidden) 1 else 0)
        }
        bytesOf(rows.insert("files", null, values)).writeBytes(bytes)
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri = steps.around {
        val folder = values!!.getAsString(MediaColumns.RELATIVE_PATH).trimEnd('/')
        val top = folder.substringBefore('/')
        val type = values.getAsString(MediaColumns.MIME_TYPE)
        val isAudio = uri.path!!.contains("/audio/media")
        require(uri.path!!.startsWith("/external_primary/")) { "Volume of $uri" }
        val folders = when {
            isAudio -> SOUND_FOLDERS
            uri.path!!.contains("/downloads") -> setOf("Download")
            type == LYRICS -> if (androidVersion == 30) setOf("Music", "Movies") else setOf("Music", "Movies", "Download", "Documents")
            else -> setOf("Download", "Documents")
        }
        require(top in folders) { "Primary directory $top not allowed for $uri" }
        require(!isAudio || type.startsWith("audio/")) { "MIME type $type cannot be inserted into $uri" }
        check(values.getAsInteger(MediaColumns.IS_PENDING) == 1) { "A song must start as pending" }
        val name = shownName(values.getAsString(MediaColumns.DISPLAY_NAME))
        val row = ContentValues().apply {
            put("_data", "$ROOT/$folder/$name")
            put("_display_name", name)
            put("relative_path", "$folder/")
            put("is_pending", 1)
            put("owner_package_name", context!!.packageName)
            put("mime_type", type)
        }
        onInsert(name)
        val id = rows.insert("files", null, row)
        check(bytesOf(id).createNewFile())
        ContentUris.withAppendedId(uri, id)
    }

    override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?): Int = steps.around {
        val id = ContentUris.parseId(uri)
        val oldPath = pathOf(id) ?: return@around 0
        checkOwn(id, oldPath)
        check(values!!.getAsInteger(MediaColumns.IS_PENDING) == 0)
        val folder = oldPath.substringBeforeLast('/')
        val wanted = shownName(values.getAsString(MediaColumns.DISPLAY_NAME))
        val taken = rows.rawQuery("SELECT _data FROM files WHERE is_pending = 0", null)
            .use { buildSet { while (it.moveToNext()) add(comparableFileName(it.getString(0))) } }
        val type = rows.rawQuery("SELECT mime_type FROM files WHERE _id = $id", null).use { it.moveToFirst(); it.getString(0) }
        // The ending of a file of no known type belongs to its name.
        val numbered = generateSequence(1) { it + 1 }.map { if (type == NO_TYPE) "$wanted ($it)" else "${wanted.substringBeforeLast('.')} ($it).${wanted.substringAfterLast('.')}" }
        val name = (sequenceOf(wanted) + numbered).first { comparableFileName("$folder/$it") !in taken }
        val changed = ContentValues().apply {
            put("_data", "$folder/$name")
            put("_display_name", name)
            put("is_pending", 0)
            put("_size", bytesOf(id).length())
        }
        rows.update("files", changed, "_id = $id", null)
    }

    override fun delete(uri: Uri, selection: String?, args: Array<out String>?): Int = steps.around {
        val id = ContentUris.parseId(uri)
        pathOf(id)?.let { checkOwn(id, it) }
        bytesOf(id).delete()
        rows.delete("files", "_id = $id", null)
    }

    override fun query(uri: Uri, columns: Array<out String>?, selection: String?, args: Array<out String>?, order: String?): Cursor =
        steps.around {
            val id = uri.lastPathSegment!!.toLongOrNull()
            val conditions = listOfNotNull(
                selection?.let { "($it)" },
                id?.let { "_id = $it" },
                "is_pending = 0".takeIf { id == null && uri.getQueryParameter("includePending") != "1" },
                "is_hidden = 0",
                "relative_path LIKE 'Download/%'".takeIf { uri.path!!.contains("/downloads") },
                "relative_path NOT LIKE 'Download/%'".takeIf { uri.path!!.contains("/audio/") },
            )
            rows.query("files", columns, conditions.joinToString(" AND "), args, null, null, order)
        }

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor = steps.around {
        val id = ContentUris.parseId(uri)
        val path = pathOf(id) ?: throw FileNotFoundException("No item at $uri")
        checkOwn(id, path)
        ParcelFileDescriptor.open(bytesOf(id), ParcelFileDescriptor.parseMode(mode))
    }

    override fun getType(uri: Uri): String? = null

    private fun checkOwn(id: Long, path: String) {
        val owner = rows.rawQuery("SELECT owner_package_name FROM files WHERE _id = $id", null).use { it.moveToFirst(); it.getString(0) }
        if (owner == context!!.packageName) return
        touchedOthers += path
        throw SecurityException("$path belongs to another app")
    }

    private fun shownName(name: String): String =
        name.replace(Regex("[\"*:<>?|]"), "_").let { if (name.substringAfterLast('.') == addsEndingFor) "$it.m4a" else it }

    private fun bytesOf(id: Long) = File(bytesFolder, "$id")

    private fun pathOf(id: Long): String? =
        rows.rawQuery("SELECT _data FROM files WHERE _id = $id", null).use { if (it.moveToFirst()) it.getString(0) else null }

    companion object {
        private const val LYRICS = "application/lrc"
        private const val NO_TYPE = "application/octet-stream"
        const val ROOT = "/storage/emulated/0"
        val SOUND_FOLDERS = setOf("Alarms", "Audiobooks", "Music", "Notifications", "Podcasts", "Recordings", "Ringtones")
    }
}
