package dev.musicplayer.music_player.system

import android.net.Uri
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import java.io.File
import java.io.IOException
import java.io.InputStream

/** Copies of picked files: never more than allowed, and nothing left behind. */
@RunWith(RobolectricTestRunner::class)
class PickedFileCopiesTest {
    @get:Rule
    val temporary = TemporaryFolder()

    private val resolver = RuntimeEnvironment.getApplication().contentResolver
    private val uri = Uri.parse("content://documents/document/7")
    private lateinit var cache: File
    private lateinit var copies: PickedFileCopies

    @Before
    fun setUp() {
        cache = temporary.newFolder("cache")
        copies = PickedFileCopies(resolver, cache)
    }

    /** A file without an end, or one that fails after [failAfter] bytes. */
    private class LongFile(private val failAfter: Long = Long.MAX_VALUE) : InputStream() {
        var readBytes = 0L

        override fun read(): Int = throw UnsupportedOperationException()

        override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
            if (readBytes >= failAfter) throw IOException("Connection lost")
            readBytes += length
            return length
        }
    }

    private fun picked(content: InputStream) = shadowOf(resolver).registerInputStream(uri, content)

    private fun filesInCache() = cache.walk().filter { it.isFile }.toList()

    @Test
    fun aFileOfJustTheLimitIsCopiedWhole() {
        val bytes = ByteArray(100_000) { (it * 7).toByte() }
        picked(bytes.inputStream())
        assertArrayEquals(bytes, copies.copy(uri, maxBytes = 100_000)!!.readBytes())
    }

    @Test
    fun aBiggerFileIsGivenUpAtTheLimitAndLeavesNothing() {
        val endless = LongFile()
        picked(endless)
        assertNull(copies.copy(uri, maxBytes = 100_000))
        assertTrue("read ${endless.readBytes}", endless.readBytes <= 100_000 + DEFAULT_BUFFER_SIZE)
        assertEquals(emptyList<File>(), filesInCache())
    }

    @Test
    fun aFileThatFailsHalfwayLeavesNothing() {
        picked(LongFile(failAfter = 50_000))
        assertThrows(PickedFileUnreadableException::class.java) { copies.copy(uri, maxBytes = 100_000) }
        assertEquals(emptyList<File>(), filesInCache())
    }

    @Test
    fun aFileThisAppMayNotReadSaysSo() {
        shadowOf(resolver).registerInputStreamSupplier(uri) { throw SecurityException("Permission Denial") }
        assertThrows(PickedFileUnreadableException::class.java) { copies.copy(uri, maxBytes = 100_000) }
        assertEquals(emptyList<File>(), filesInCache())
    }

    @Test
    fun theStartDeletesOldCopiesAndNothingElse() {
        val old = File(cache, "file_picker/6f0c/holiday.mp4").apply { parentFile!!.mkdirs(); writeText("old") }
        picked(byteArrayOf(1).inputStream())
        val unread = copies.copy(uri, maxBytes = 10)!!
        val other = File(cache, "artwork/1.jpg").apply { parentFile!!.mkdirs(); writeText("cover") }

        copies.deleteLeftovers()

        assertFalse(File(cache, "file_picker").exists())
        assertFalse(old.exists() || unread.exists())
        assertEquals(listOf(other), filesInCache())
        copies.deleteLeftovers()
    }
}
