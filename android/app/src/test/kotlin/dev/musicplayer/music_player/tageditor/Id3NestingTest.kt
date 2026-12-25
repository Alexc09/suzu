package dev.musicplayer.music_player.tageditor

import android.os.ParcelFileDescriptor
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import java.util.zip.DeflaterOutputStream
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** Made-up ID3 tags. TagLib 2.1.1 ends its program on each of those that are not safe. */
@RunWith(RobolectricTestRunner::class)
class Id3NestingTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val sound = ByteArray(200_000) { (it * 7).toByte() }

    @Test
    fun `an audiobook with many chapters, titles and pictures is safe`() {
        for (version in listOf(3, 4)) {
            val chapters = List(400) { index ->
                val picture = frame("APIC", ByteArray(if (index % 50 == 0) 300_000 else 900) { -1 }, version)
                frame("CHAP", CHAPTER_START + frame("TIT2", "\u0000CHAPTER $index".toByteArray(), version) + picture, version)
            }
            val names = join(List(200) { "CHAP%03d\u0000".format(it).toByteArray() })
            val contents = frame("CTOC", "toc\u0000".toByteArray() + byteArrayOf(3, 200.toByte()) + names, version)
            val frames = join(listOf(contents) + chapters)
            assertTrue("version $version", isSafe(tag(version, frames) + sound))
            val encoded = if (version == 3) unsynchronised(frames) else frames
            assertTrue("version $version, encoded", isSafe(tag(version, encoded, UNSYNCHRONISED) + sound))
        }
    }

    @Test
    fun `chapter names in texts of a very long file do no harm`() {
        for (title in listOf("CHAPTER ONE", "CHAPTER 18", "CTOC CHAP88")) {
            val file = temp.newFile().apply { writeBytes(tag(4, frame("TIT2", "\u0000$title".toByteArray(), 4)) + sound) }
            RandomAccessFile(file, "rw").use { it.setLength(300L * 1024 * 1024) }
            assertTrue(title, isSafe(file))
        }
        assertTrue(isSafe(join(List(5_000) { "CHAP".toByteArray() + byteArrayOf(0, 0, 3, 4, 0, -1) }) + sound))
        assertTrue(isSafe("CHAP".toByteArray()))
        assertTrue(isSafe(ByteArray(0)))
    }

    @Test
    fun `chapters inside each other without end are not safe`() {
        for (version in listOf(3, 4)) {
            val tag = tag(version, nested(version))
            assertUnsafe("start$version", tag + sound)
            assertUnsafe("behind$version", ByteArray(3_000) + tag + sound)
        }
    }

    @Test
    fun `nor in a chunk of a WAV, where the tag needs no name`() {
        val tag = tag(4, nested(4)).also { it[0] = 0 }
        val chunk = "id3 ".toByteArray() + littleEndian(tag.size) + tag
        val format = "fmt ".toByteArray() + littleEndian(16) + byteArrayOf(1, 0, 1, 0) + littleEndian(8_000) + littleEndian(16_000) + byteArrayOf(2, 0, 16, 0)
        assertUnsafe("chunk", "RIFF".toByteArray() + littleEndian(4 + format.size + chunk.size) + "WAVE".toByteArray() + format + chunk)
    }

    @Test
    fun `nor with a data length that reaches far behind the chapter`() {
        val each = 32
        val frames = List(LEVELS) { index ->
            header("CHAP", 5, 4, flags = 0x01) + size(each * (LEVELS - index) - 14, 4) + CHAPTER_START
        }
        assertUnsafe("length", tag(4, join(frames)) + sound)
    }

    @Test
    fun `nor compressed, also when the encoding moves the flags`() {
        val packed = size(28 * LEVELS + CHAPTER_START.size, 3) +
            ByteArrayOutputStream().also { out -> DeflaterOutputStream(out).use { it.write(CHAPTER_START + nested(3)) } }.toByteArray()
        val content = packed.copyOf(packed.size or 0xFF)
        val chapter = header("CHAP", content.size, 3, flags = 0x80) + content
        assertUnsafe("compressed", tag(3, chapter + ByteArray(20)) + sound)
        assertUnsafe("moved", tag(3, unsynchronised(chapter) + ByteArray(20), UNSYNCHRONISED) + sound)
    }

    @Test
    fun `nor behind more tag names than are looked at`() {
        assertUnsafe("many", join(List(100_000) { "ID3".toByteArray() }) + tag(4, nested(4)) + sound)
    }

    @Test
    fun `the place that the song is read from stays`() {
        val file = temp.newFile().apply { writeBytes(sound) }
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { song ->
            assertTrue(SafeForTagLib.check(song))
            assertEquals(sound.size, ParcelFileDescriptor.AutoCloseInputStream(song).readBytes().size)
        }
    }

    private fun assertUnsafe(name: String, bytes: ByteArray) = assertFalse(name, isSafe(bytes))

    private fun isSafe(bytes: ByteArray) = isSafe(temp.newFile().apply { writeBytes(bytes) })

    private fun isSafe(file: File): Boolean = FileChannel.open(file.toPath()).use(SafeForTagLib::check)

    private fun tag(version: Int, frames: ByteArray, flags: Int = 0) =
        "ID3".toByteArray() + byteArrayOf(version.toByte(), 0, flags.toByte()) + size(frames.size, 4) + frames

    /** [LEVELS] chapters, each inside the one before. */
    private fun nested(version: Int): ByteArray {
        val each = 28
        val bytes = ByteBuffer.allocate(each * LEVELS)
        for (level in LEVELS downTo 1) bytes.put(header("CHAP", each * level - 10, version)).put(CHAPTER_START)
        return bytes.array()
    }

    private fun frame(name: String, content: ByteArray, version: Int) = header(name, content.size, version) + content

    private fun header(name: String, size: Int, version: Int, flags: Int = 0) =
        name.toByteArray() + size(size, version) + byteArrayOf(0, flags.toByte())

    private fun size(size: Int, version: Int): ByteArray {
        val bits = if (version == 4) 7 else 8
        return ByteArray(4) { ((size shr (bits * (3 - it))) and ((1 shl bits) - 1)).toByte() }
    }

    private fun littleEndian(value: Int) = size(value, 3).reversedArray()

    private fun unsynchronised(bytes: ByteArray): ByteArray {
        val encoded = ByteArrayOutputStream()
        for (byte in bytes) {
            encoded.write(byte.toInt())
            if (byte.toInt() == -1) encoded.write(0)
        }
        return encoded.toByteArray()
    }

    private fun join(parts: List<ByteArray>) = ByteBuffer.allocate(parts.sumOf { it.size }).apply { parts.forEach(::put) }.array()

    private companion object {
        const val LEVELS = 3_000
        const val UNSYNCHRONISED = 0x80

        /** A name, then the times and places of its start and end. */
        val CHAPTER_START = byteArrayOf('a'.code.toByte(), 0) + ByteArray(16)
    }
}
