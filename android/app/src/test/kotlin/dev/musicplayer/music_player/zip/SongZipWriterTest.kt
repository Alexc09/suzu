package dev.musicplayer.music_player.zip

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.io.RandomAccessFile
import java.util.zip.ZipFile
import kotlin.random.Random

class SongZipWriterTest {
    @get:Rule
    val folder = TemporaryFolder()

    private fun bytes(seed: Int, size: Int) = Random(seed).nextBytes(size)

    private fun source(name: String, bytes: ByteArray) = ZipSource(name) { ByteArrayInputStream(bytes) }

    @Test
    fun unzipsToTheSameBytes() {
        val songs = mapOf("first.mp3" to bytes(1, 700_000), "日本語 (2).flac" to bytes(2, 3), "empty.ogg" to ByteArray(0))
        val file = folder.newFile("a.zip")
        val progress = mutableListOf<Long>()
        SongZipWriter().write(file.outputStream(), "List.m3u8", "#EXTM3U\nfirst.mp3\n", songs.map { source(it.key, it.value) }) {
            progress += it
        }
        ZipFile(file).use { zip ->
            assertEquals(listOf("List.m3u8") + songs.keys, zip.entries().toList().map { it.name })
            assertEquals("#EXTM3U\nfirst.mp3\n", zip.getInputStream(zip.getEntry("List.m3u8")).readBytes().decodeToString())
            for ((name, content) in songs) assertArrayEquals(content, zip.getInputStream(zip.getEntry(name)).readBytes())
        }
        assertEquals(700_003L, progress.last())
        // Copied, not compressed: only headers and block marks are added.
        assertTrue(file.length() in 700_003L..701_500L)
    }

    @Test
    fun neverCompressesWhatCouldBeSmaller() {
        val output = ByteArrayOutputStream()
        SongZipWriter().write(output, "l.m3u8", "", listOf(source("silence.wav", ByteArray(500_000)))) {}
        assertTrue(output.size() > 500_000)
    }

    /** 70,000 files: more than a zip without ZIP64 can list. */
    @Test
    fun holdsMoreFilesThanAnOldZipCan() {
        val file = folder.newFile("many.zip")
        val songs = (0 until 70_000).map { source("$it.mp3", byteArrayOf(it.toByte())) }
        file.outputStream().buffered().use { SongZipWriter(16).write(it, "l.m3u8", "", songs) {} }
        ZipFile(file).use { zip ->
            assertEquals(70_001, zip.size())
            assertArrayEquals(byteArrayOf(69_999.toByte()), zip.getInputStream(zip.getEntry("69999.mp3")).readBytes())
        }
    }

    /**
     * Over 4 GB: five songs of 1 GB of zeros, then a small one. The output file is sparse (zeros are
     * skipped, not written), so the disk holds only a few MB.
     */
    @Test
    fun holdsMoreThanFourGigabytes() {
        val file = folder.newFile("large.zip")
        val gigabyte = 1L shl 30
        val last = bytes(3, 1000)
        val songs = (1..5).map { ZipSource("$it.wav") { ZerosStream(gigabyte) } } + source("last.mp3", last)
        SongZipWriter().write(SparseOutput(file), "l.m3u8", "", songs) {}
        assertTrue(file.length() > 5 * gigabyte)
        ZipFile(file).use { zip ->
            assertEquals(7, zip.size())
            assertEquals(gigabyte, zip.getEntry("5.wav").size)
            // Its place in the file is past 4 GB.
            assertArrayEquals(last, zip.getInputStream(zip.getEntry("last.mp3")).readBytes())
        }
    }

    @Test
    fun namesTheSongThatCantBeRead() {
        val broken = object : InputStream() {
            override fun read(): Int = throw IOException("taken out")
        }
        for (open in listOf<() -> InputStream>({ broken }, { throw IOException("gone") }, { throw SecurityException("no") })) {
            val error = assertThrows(SongUnreadableException::class.java) {
                SongZipWriter().write(ByteArrayOutputStream(), "l.m3u8", "", listOf(ZipSource("b.mp3", open))) {}
            }
            assertEquals("b.mp3", error.nameInZip)
        }
    }

    @Test
    fun refusesNamesThatCouldLeaveTheFolderOrCollide() {
        for (name in listOf("../a.mp3", "/a.mp3", "x\\a.mp3", "..", ".", "", "L.M3U8")) {
            assertThrows(IllegalArgumentException::class.java) {
                SongZipWriter().write(ByteArrayOutputStream(), "l.m3u8", "", listOf(source(name, ByteArray(1)))) {}
            }
        }
    }

    private class ZerosStream(private var left: Long) : InputStream() {
        override fun read(): Int = if (left-- > 0) 0 else -1

        override fun read(b: ByteArray, off: Int, len: Int): Int {
            if (left <= 0) return -1
            val count = minOf(len.toLong(), left).toInt()
            b.fill(0, off, off + count)
            left -= count
            return count
        }
    }

    private class SparseOutput(file: File) : OutputStream() {
        private val target = RandomAccessFile(file, "rw")

        override fun write(b: Int) = target.write(b)

        override fun write(b: ByteArray, off: Int, len: Int) {
            val isZeros = (off until off + len).all { b[it] == 0.toByte() }
            if (isZeros) target.seek(target.filePointer + len) else target.write(b, off, len)
        }

        override fun close() = target.close()
    }
}
