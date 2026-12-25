package dev.musicplayer.music_player.tageditor

import android.os.ParcelFileDescriptor
import java.io.File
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

/** Made-up MP4 boxes. */
@RunWith(RobolectricTestRunner::class)
class Mp4NestingTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val start = box("ftyp", "M4A ".toByteArray() + ByteArray(4))
    private val sound = box("mdat", ByteArray(64))

    @Test
    fun `an ordinary song is safe`() {
        val ilst = box("ilst", box("covr", box("data", ByteArray(20_000))))
        val meta = box("meta", ByteArray(4) + box("hdlr", ByteArray(25)) + ilst)
        val table = box("stbl", box("stsd", ByteArray(8) + box("mp4a", ByteArray(28))) + box("stco", ByteArray(40)))
        val track = box("trak", box("mdia", box("minf", table)))
        assertTrue(isSafe(start + box("moov", box("mvhd", ByteArray(100)) + track + box("udta", meta)) + sound))
        assertTrue("in many parts", isSafe(start + many(5_000, box("moof", box("traf", box("tfhd", ByteArray(8))))) + sound))
    }

    @Test
    fun `boxes nested without end are not`() {
        for (type in listOf("udta", "trak", "meta", "stsd")) assertFalse(type, isSafe(start + nested(type, 8_000) + sound))
        assertFalse("behind the song", isSafe(start + box("moov", ByteArray(0)) + sound + nested("moov", 8_000)))
        assertFalse("with long sizes", isSafe(start + nested("moov", 8_000, isLong = true)))
    }

    /** TagLib lets a box reach beyond the one around it, so this one is as deep. */
    @Test
    fun `also when each box says that it ends early`() {
        val boxes = ByteBuffer.allocate(8 * 8_000 + 8)
        repeat(8_000) { boxes.putInt(9).put("moov".toByteArray()) }
        assertFalse(isSafe(start + boxes.array()))
    }

    @Test
    fun `files of another type and broken ones end the walk`() {
        for (bytes in listOf(ByteArray(0), "ID3".toByteArray(), "fLaC".toByteArray() + ByteArray(100), ByteArray(50) { -1 }, start.copyOf(5))) {
            assertTrue(isSafe(bytes))
        }
    }

    @Test
    fun `the place that the song is read from stays`() {
        val file = temp.newFile().apply { writeBytes(start + sound) }
        ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { song ->
            assertTrue(Mp4Nesting.isSafe(song))
            assertEquals(start.size + sound.size, ParcelFileDescriptor.AutoCloseInputStream(song).readBytes().size)
        }
    }

    private fun isSafe(bytes: ByteArray): Boolean {
        val file: File = temp.newFile().apply { writeBytes(bytes) }
        return FileChannel.open(file.toPath()).use(Mp4Nesting::isSafe)
    }

    private fun many(count: Int, bytes: ByteArray) = ByteArray(count * bytes.size) { bytes[it % bytes.size] }

    private fun nested(type: String, depth: Int, isLong: Boolean = false): ByteArray {
        val before = when (type) {
            "meta" -> 4
            "stsd" -> 8
            else -> 0
        }
        val each = (if (isLong) 16 else 8) + before
        val boxes = ByteBuffer.allocate(each * depth)
        for (level in depth downTo 1) {
            val size = each * level
            if (isLong) boxes.putInt(1).put(type.toByteArray()).putLong(size.toLong()) else boxes.putInt(size).put(type.toByteArray())
            boxes.position(boxes.position() + before)
        }
        return boxes.array()
    }

    private fun box(type: String, content: ByteArray): ByteArray =
        ByteBuffer.allocate(8 + content.size).putInt(8 + content.size).put(type.toByteArray()).put(content).array()
}
