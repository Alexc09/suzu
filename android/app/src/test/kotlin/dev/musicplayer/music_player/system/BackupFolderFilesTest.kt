package dev.musicplayer.music_player.system

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.Bundle
import android.os.ParcelFileDescriptor
import android.provider.DocumentsContract
import android.provider.DocumentsContract.Document
import android.system.ErrnoException
import android.system.OsConstants
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import java.io.File
import java.io.FileDescriptor

/** Writing, listing, reading and deleting backup files through a stand-in documents provider. */
@RunWith(RobolectricTestRunner::class)
class BackupFolderFilesTest {
    private lateinit var provider: FakeFolderProvider
    private val treeUri: Uri = DocumentsContract.buildTreeDocumentUri(AUTHORITY, ROOT_ID)
    private var hasAccess = true
    private lateinit var files: BackupFolderFiles

    /** What a sync does; by default nothing, and each one is counted. */
    private var onSync: (FileDescriptor) -> Unit = {}
    private var syncCount = 0

    @get:Rule
    val temporary = TemporaryFolder()
    private lateinit var cache: File

    @Before
    fun setUp() {
        val resolver = RuntimeEnvironment.getApplication().contentResolver
        cache = temporary.newFolder("cache")
        provider = Robolectric.setupContentProvider(FakeFolderProvider::class.java, AUTHORITY)
        files = BackupFolderFiles(
            resolver,
            PickedFileCopies(resolver, cache),
            syncToDisk = {
                syncCount++
                onSync(it)
            },
        ) { hasAccess }
    }

    private fun bytesOf(fileName: String): ByteArray {
        val copy = files.copy(treeUri, fileName, maxBytes = 1_000_000)!!
        return copy.readBytes().also { copy.delete() }
    }

    private fun filesInCache() = cache.walk().filter { it.isFile }.toList()

    @Test
    fun writesListsReadsAndDeletesAFile() {
        val bytes = byteArrayOf(0x50, 0x4B, 3, 4, 0, -1)
        files.write(treeUri, "backup-2026-12-06-0900.zip", bytes)

        val listed = files.list(treeUri)
        assertEquals(listOf("backup-2026-12-06-0900.zip"), listed.map { it.name })
        assertEquals(bytes.size.toLong(), listed.single().sizeBytes)
        assertTrue(listed.single().modifiedAtMs > 0)
        assertArrayEquals(bytes, bytesOf("backup-2026-12-06-0900.zip"))

        files.delete(treeUri, "backup-2026-12-06-0900.zip")
        assertEquals(emptyList<FolderFile>(), files.list(treeUri))
    }

    @Test
    fun aSecondWriteReplacesTheFileAndCutsItsTail() {
        files.write(treeUri, "notes.json", ByteArray(10) { 7 })
        files.write(treeUri, "notes.json", byteArrayOf(1, 2))
        assertEquals(1, files.list(treeUri).size)
        assertArrayEquals(byteArrayOf(1, 2), bytesOf("notes.json"))
    }

    @Test
    fun aFileOfTheAppIsCopiedIn() {
        val bytes = ByteArray(100_000) { (it * 7).toByte() }
        val source = File.createTempFile("source", ".zip").apply { writeBytes(bytes) }
        assertEquals("tags.zip", files.write(treeUri, "tags.zip", source))
        assertArrayEquals(bytes, bytesOf("tags.zip"))
    }

    @Test
    fun aNewFileThatCouldNotBeWrittenIsDeleted() {
        provider.isFull = true
        assertThrows(ExportWriteFailedException::class.java) {
            files.write(treeUri, "backup-2026-12-06-0900.zip", byteArrayOf(1, 2))
        }
        assertEquals(emptyList<FolderFile>(), files.list(treeUri))
    }

    @Test
    fun aFileIsOnTheDiskBeforeTheWriteEnds() {
        var sizeAtSync = 0L
        onSync = {
            assertTrue(it.valid())
            sizeAtSync = provider.folder.resolve("tags.zip").length()
        }
        val source = File.createTempFile("source", ".zip").apply { writeBytes(ByteArray(100_000)) }
        files.write(treeUri, "tags.zip", source)
        assertEquals(1, syncCount)
        assertEquals(100_000L, sizeAtSync)
    }

    @Test
    fun aProviderThatCanNotSyncSavesAllTheSame() {
        onSync = { throw ErrnoException("fsync", OsConstants.EINVAL) }
        files.write(treeUri, "tags.zip", byteArrayOf(1, 2))
        assertArrayEquals(byteArrayOf(1, 2), bytesOf("tags.zip"))
    }

    @Test
    fun aFileThatDoesNotReachTheDiskIsAFailedWrite() {
        onSync = { throw ErrnoException("fsync", OsConstants.EIO) }
        assertThrows(ExportWriteFailedException::class.java) { files.write(treeUri, "tags.zip", byteArrayOf(1, 2)) }
        assertEquals(emptyList<FolderFile>(), files.list(treeUri))
    }

    @Test
    fun foldersAreNotListed() {
        provider.folder.resolve("Old phone").mkdirs()
        files.write(treeUri, "a.zip", byteArrayOf(1))
        assertEquals(listOf("a.zip"), files.list(treeUri).map { it.name })
    }

    @Test
    fun deletingAFileThatIsNotThereDoesNothing() {
        files.write(treeUri, "keep.txt", byteArrayOf(1))
        files.delete(treeUri, "gone.zip")
        assertEquals(listOf("keep.txt"), files.list(treeUri).map { it.name })
    }

    @Test
    fun readingAMissingFileSaysSo() {
        assertThrows(FolderFileNotFoundException::class.java) { files.copy(treeUri, "nope.zip", maxBytes = 10) }
    }

    @Test
    fun aFileIsCopiedUpToTheLimitAndABiggerOneLeavesNothing() {
        files.write(treeUri, "a.zip", ByteArray(100_000) { 7 })
        val copy = files.copy(treeUri, "a.zip", maxBytes = 100_000)!!
        assertEquals(100_000L, copy.length())
        assertEquals(listOf(copy), filesInCache())
        copy.delete()
        assertNull(files.copy(treeUri, "a.zip", maxBytes = 99_999))
        assertEquals(emptyList<File>(), filesInCache())
    }

    @Test
    fun aFileThatCanNotBeOpenedIsAFailedReadAndLeavesNothing() {
        files.write(treeUri, "a.zip", byteArrayOf(1))
        provider.isLocked = true
        assertThrows(FolderFileReadFailedException::class.java) { files.copy(treeUri, "a.zip", maxBytes = 10) }
        assertEquals(emptyList<File>(), filesInCache())
    }

    @Test
    fun withoutWriteAccessNothingIsWritten() {
        hasAccess = false
        assertThrows(ExportFolderUnavailableException::class.java) {
            files.write(treeUri, "a.zip", byteArrayOf(1))
        }
        assertEquals(emptyList<FolderFile>(), files.list(treeUri))
    }

    @Test
    fun aFolderThatIsGoneIsUnavailable() {
        provider.isGone = true
        assertThrows(ExportFolderUnavailableException::class.java) { files.list(treeUri) }
    }

    /** One flat folder in a temporary directory; document ids are the file names. */
    class FakeFolderProvider : ContentProvider() {
        val folder: File = createTempFolder()
        var isGone = false

        /** Files can be made, but nothing can be written into them. */
        var isFull = false

        /** The files are listed, but can't be opened. */
        var isLocked = false

        override fun onCreate() = true

        override fun query(
            uri: Uri,
            projection: Array<out String>?,
            selection: String?,
            selectionArgs: Array<out String>?,
            sortOrder: String?,
        ): Cursor {
            if (isGone) throw IllegalArgumentException("Missing file for $uri")
            val columns = projection ?: arrayOf(Document.COLUMN_DOCUMENT_ID)
            val cursor = MatrixCursor(columns)
            val children = uri.lastPathSegment == "children"
            val shown = if (children) folder.listFiles().orEmpty().toList()
            else listOf(folder.resolve(DocumentsContract.getDocumentId(uri)))
            for (file in shown) {
                cursor.addRow(columns.map { column -> valueOf(file, column) })
            }
            return cursor
        }

        private fun valueOf(file: File, column: String): Any? = when (column) {
            Document.COLUMN_DOCUMENT_ID -> file.name
            Document.COLUMN_DISPLAY_NAME -> file.name
            Document.COLUMN_MIME_TYPE -> if (file.isDirectory) Document.MIME_TYPE_DIR else "application/zip"
            Document.COLUMN_SIZE -> file.length()
            Document.COLUMN_LAST_MODIFIED -> file.lastModified()
            else -> null
        }

        override fun call(method: String, arg: String?, extras: Bundle?): Bundle? {
            val uri = extras?.getParcelable<Uri>(EXTRA_URI) ?: return null
            return when (method) {
                METHOD_CREATE_DOCUMENT -> {
                    val name = extras.getString(Document.COLUMN_DISPLAY_NAME)!!
                    folder.resolve(name).createNewFile()
                    Bundle().apply {
                        putParcelable(
                            EXTRA_URI,
                            DocumentsContract.buildDocumentUriUsingTree(uri, name),
                        )
                    }
                }
                METHOD_DELETE_DOCUMENT -> {
                    folder.resolve(DocumentsContract.getDocumentId(uri)).delete()
                    Bundle()
                }
                else -> null
            }
        }

        override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
            if (isLocked) throw SecurityException("Permission Denial")
            val file = folder.resolve(DocumentsContract.getDocumentId(uri))
            return ParcelFileDescriptor.open(file, ParcelFileDescriptor.parseMode(if (isFull) "r" else mode))
        }

        override fun getType(uri: Uri): String? = null
        override fun insert(uri: Uri, values: ContentValues?): Uri? = null
        override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?) = 0
        override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<out String>?) = 0

        private companion object {
            // DocumentsContract's hidden method names.
            const val METHOD_CREATE_DOCUMENT = "android:createDocument"
            const val METHOD_DELETE_DOCUMENT = "android:deleteDocument"
            const val EXTRA_URI = "uri"

            fun createTempFolder(): File =
                File.createTempFile("backup-folder", "").apply { delete(); mkdirs() }
        }
    }

    private companion object {
        const val AUTHORITY = "test.backup.documents"
        const val ROOT_ID = "root"
    }
}
