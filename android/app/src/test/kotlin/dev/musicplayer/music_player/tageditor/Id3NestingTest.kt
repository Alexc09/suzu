package dev.musicplayer.music_player.tageditor

import android.os.ParcelFileDescriptor
import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** Made-up ID3 tags. */
@RunWith(RobolectricTestRunner::class)
class Id3NestingTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val sound = ByteArray(200_000) { (it * 7).toByte() }

    @Test
    fun `an audiobook with many chapters, titles and pictures is safe`() {
        for (isVersion4 in listOf(true, false)) {
            val chapters = List(400) { index ->
                val picture = frame("APIC", ByteArray(if (index % 50 == 0) 300_000 else 900), isVersion4)
                chapter(frame("TIT2", "Part $index".toByteArray(), isVersion4) + picture, isVersion4)
            }
            val contents = frame("CTOC", "toc".toByteArray() + ByteArray(3) + ByteArray(4_000) { 'c'.code.toByte() }, isVersion4)
            assertTrue("version 4: $isVersion4", isSafe(join(listOf(contents) + chapters) + sound))
        }
    }

    @Test
    fun `chapters inside each other without end are not`() {
        for (isVersion4 in listOf(true, false)) {
            val tag = nested(2_000, isVersion4)
            assertFalse("at the start", isSafe(tag + sound))
            assertFalse("behind the sound", isSafe(sound + tag))
        }
        assertFalse("compressed", isSafe(chapter(ByteArray(50), isVersion4 = true).also { it[9] = 0x08 } + sound))
    }

    @Test
    fun `the names by chance in the sound do no harm`() {
        val names = join(List(5_000) { "CHAP".toByteArray() + byteArrayOf(-1, it.toByte(), 3, 4, -1, -1) + ByteArray(20) })
        assertTrue(isSafe(names + sound))
        assertTrue(isSafe("CHAP".toByteArray()))
        assertTrue(isSafe(ByteArray(0)))
    }

    @Test
    fun `the place that the song is read from stays`() {
        val file = temp.newFile().apply { writeBytes(sound) }
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { song ->
            assertTrue(SafeForTagLib.check(song))
            assertEquals(sound.size, ParcelFileDescriptor.AutoCloseInputStream(song).readBytes().size)
        }
    }

    private fun isSafe(bytes: ByteArray): Boolean =
        FileChannel.open(temp.newFile().apply { writeBytes(bytes) }.toPath()).use(SafeForTagLib::check)

    private fun nested(depth: Int, isVersion4: Boolean): ByteArray {
        val each = 28
        val bytes = ByteBuffer.allocate(each * depth)
        for (level in depth downTo 1) bytes.put(header("CHAP", each * level - 10, isVersion4)).put(CHAPTER_START)
        return bytes.array()
    }

    private fun chapter(frames: ByteArray, isVersion4: Boolean) = frame("CHAP", CHAPTER_START + frames, isVersion4)

    private fun frame(name: String, content: ByteArray, isVersion4: Boolean) = header(name, content.size, isVersion4) + content

    private fun header(name: String, size: Int, isVersion4: Boolean): ByteArray {
        val bits = if (isVersion4) 7 else 8
        val sizeBytes = ByteArray(4) { ((size shr (bits * (3 - it))) and ((1 shl bits) - 1)).toByte() }
        return name.toByteArray() + sizeBytes + ByteArray(2)
    }

    private fun join(parts: List<ByteArray>) = ByteBuffer.allocate(parts.sumOf { it.size }).apply { parts.forEach(::put) }.array()

    private companion object {
        /** An empty name, then the times and places of its start and end. */
        val CHAPTER_START = byteArrayOf('a'.code.toByte(), 0) + ByteArray(16)
    }
}
