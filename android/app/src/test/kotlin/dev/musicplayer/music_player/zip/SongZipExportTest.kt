package dev.musicplayer.music_player.zip

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.system.ErrnoException
import android.system.OsConstants
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import java.io.ByteArrayInputStream
import java.io.File
import java.io.IOException
import java.util.concurrent.CancellationException
import java.util.zip.ZipFile

/** A whole zip or none, through a stand-in media store. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class SongZipExportTest {
    private lateinit var store: FakeMediaStore
    private lateinit var unfinished: UnfinishedZip
    private val resolver get() = RuntimeEnvironment.getApplication().contentResolver
    private val song = ByteArray(600_000) { it.toByte() }
    private var free: Long? = null

    @Before
    fun setUp() {
        store = Robolectric.setupContentProvider(FakeMediaStore::class.java, MediaStore.AUTHORITY)
        unfinished = UnfinishedZip(RuntimeEnvironment.getApplication())
    }

    private fun export() = SongZipExport(ZipFiles(resolver), unfinished, freeBytes = { free })

    private fun save(
        songs: List<ZipSource> = listOf(ZipSource("a.mp3") { ByteArrayInputStream(song) }),
        beforeFinish: () -> Unit = {},
        onCopied: (Long) -> Unit = {},
    ) = export().save(DownloadZipTarget(resolver), "List.zip", "List.m3u8", "#EXTM3U\n", songs, song.size.toLong(), beforeFinish, onCopied)

    @Test
    fun aWholeZipShowsInDownloadUnderTheNameItGot() {
        store.nameGiven = "List (1).zip"
        assertEquals("List (1).zip", save { assertEquals(true, store.isPending) })
        assertEquals(false, store.isPending)
        ZipFile(store.file).use { assertArrayEquals(song, it.getInputStream(it.getEntry("a.mp3")).readBytes()) }
        assertNull(export().takeInterrupted())
        assertTrue(store.file.exists())
    }

    @Test
    fun aCancelAfterTheLastSongStillLeavesNoFile() {
        var copied = 0L
        assertThrows(CancellationException::class.java) {
            save(beforeFinish = { throw CancellationException() }) { copied = it }
        }
        assertEquals(song.size.toLong(), copied)
        assertTrue(!store.file.exists())
    }

    @Test
    fun noHalfFileAfterCancelOrASongThatCantBeRead() {
        assertThrows(CancellationException::class.java) { save { throw CancellationException() } }
        assertTrue(!store.file.exists())

        val error = assertThrows(ZipFailedException::class.java) {
            save(listOf(ZipSource("a.mp3") { ByteArrayInputStream(song) }, ZipSource("b.mp3") { throw IOException("gone") }))
        }
        assertEquals(ZipProblem.SONG_UNREADABLE, error.problem)
        assertEquals("b.mp3", error.songName)
        assertTrue(!store.file.exists())
    }

    @Test
    fun tooLittleSpaceIsSaidBeforeTheFirstSong() {
        free = song.size - 1L
        var copied = 0L
        val error = assertThrows(ZipFailedException::class.java) { save { copied = it } }
        assertEquals(ZipProblem.NO_SPACE, error.problem)
        assertEquals(0L, copied)
        assertTrue(!store.file.exists())
    }

    @Test
    fun aFolderThatIsGone() {
        store.failsInsert = true
        assertEquals(ZipProblem.FOLDER_UNAVAILABLE, assertThrows(ZipFailedException::class.java) { save() }.problem)
    }

    @Test
    fun theHalfFileOfAClosedAppIsDeletedAtTheNextStartOnce() {
        val file = DownloadZipTarget(resolver).create("List.zip")
        store.file.writeBytes(ByteArray(10))
        unfinished.remember(UnfinishedZip.Entry(file, "List.zip"))
        assertEquals("List.zip", export().takeInterrupted())
        assertTrue(!store.file.exists())
        assertNull(export().takeInterrupted())
    }

    @Test
    fun fullStorageAndTooLargeForTheCardAreToldApart() {
        fun problem(errno: Int) = SongZipExport.problemOf(IOException("write", ErrnoException("write", errno)))
        assertEquals(ZipProblem.NO_SPACE, problem(OsConstants.ENOSPC))
        assertEquals(ZipProblem.TOO_LARGE, problem(OsConstants.EFBIG))
        assertEquals(ZipProblem.WRITE_FAILED, SongZipExport.problemOf(IOException("write")))
    }

    class FakeMediaStore : ContentProvider() {
        val file: File by lazy { File(RuntimeEnvironment.getApplication().cacheDir, "download.zip") }
        var isPending: Boolean? = null
        var nameGiven: String? = null
        var failsInsert = false

        override fun onCreate() = true

        override fun insert(uri: Uri, values: ContentValues?): Uri? {
            if (failsInsert) throw IllegalStateException("Volume not found")
            isPending = values!!.getAsInteger(MediaStore.MediaColumns.IS_PENDING) == 1
            nameGiven = nameGiven ?: values.getAsString(MediaStore.MediaColumns.DISPLAY_NAME)
            file.createNewFile()
            return Uri.withAppendedPath(uri, "7")
        }

        override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?): Int {
            isPending = values!!.getAsInteger(MediaStore.MediaColumns.IS_PENDING) == 1
            return 1
        }

        override fun delete(uri: Uri, selection: String?, args: Array<out String>?): Int = if (file.delete()) 1 else 0

        override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor =
            ParcelFileDescriptor.open(file, ParcelFileDescriptor.parseMode(mode))

        override fun query(uri: Uri, columns: Array<out String>?, s: String?, a: Array<out String>?, o: String?): Cursor =
            MatrixCursor(arrayOf(OpenableColumns.DISPLAY_NAME)).apply { addRow(arrayOf(nameGiven)) }

        override fun getType(uri: Uri): String? = null
    }
}
