package dev.musicplayer.music_player.tageditor

import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

/** Made-up MP4 box trees: ftyp, moov (mvhd, udta/meta/ilst), mdat. */
class Mp4CoverRemoverTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val title = box("©nam", box("data", bytes(0, 0, 0, 1, 0, 0, 0, 0) + "Made up".toByteArray()))
    private val artist = box("©ART", box("data", bytes(0, 0, 0, 1, 0, 0, 0, 0) + "Nobody".toByteArray()))
    private val cover = box("covr", box("data", bytes(0, 0, 0, 14, 0, 0, 0, 0) + ByteArray(40) { it.toByte() }))
    private val audio = box("mdat", ByteArray(64) { (it * 3).toByte() })

    private fun song(vararg ilstItems: ByteArray): ByteArray {
        val meta = box("meta", ByteArray(4) + box("hdlr", ByteArray(25)) + box("ilst", *ilstItems))
        val moov = box("moov", box("mvhd", ByteArray(100)), box("udta", meta))
        return box("ftyp", "M4A ".toByteArray() + ByteArray(4)) + moov + audio
    }

    @Test
    fun movesTheCoverIntoFreeSpaceAndKeepsEverythingElseInPlace() {
        val before = song(title, cover, artist)
        val file = write(before)

        assertTrue(Mp4CoverRemover.removeCovers(file))

        val after = file.readBytes()
        assertEquals(before.size, after.size)
        // The audio is at the same place, byte for byte, so the chunk offsets stay right.
        assertArrayEquals(audio, after.copyOfRange(after.size - audio.size, after.size))
        val expectedMeta = box(
            "meta",
            ByteArray(4) + box("hdlr", ByteArray(25)) + box("ilst", title, artist) + box("free", ByteArray(cover.size - 8)),
        )
        val expected = box("ftyp", "M4A ".toByteArray() + ByteArray(4)) +
            box("moov", box("mvhd", ByteArray(100)), box("udta", expectedMeta)) + audio
        assertArrayEquals(expected, after)
    }

    @Test
    fun removesEveryCover() {
        val file = write(song(cover, title, cover))
        assertTrue(Mp4CoverRemover.removeCovers(file))
        assertFalse(String(file.readBytes(), Charsets.ISO_8859_1).contains("covr"))
        assertTrue(String(file.readBytes(), Charsets.ISO_8859_1).contains("©nam"))
    }

    @Test
    fun aSongWithoutACoverIsLeftAsItIs() {
        val before = song(title, artist)
        val file = write(before)
        assertTrue(Mp4CoverRemover.removeCovers(file))
        assertArrayEquals(before, file.readBytes())
    }

    @Test
    fun aSongWithNoTagAtAllIsLeftAsItIs() {
        val before = box("ftyp", ByteArray(8)) + box("moov", box("mvhd", ByteArray(100))) + audio
        val file = write(before)
        assertTrue(Mp4CoverRemover.removeCovers(file))
        assertArrayEquals(before, file.readBytes())
    }

    @Test
    fun aFileThatIsNotAnMp4IsRefused() {
        val file = write("ID3 not an mp4 at all".toByteArray())
        assertFalse(Mp4CoverRemover.removeCovers(file))
    }

    @Test
    fun aBoxSizeRunningPastItsParentIsRefusedWithoutWriting() {
        val broken = song(title, cover).also { bytes ->
            // Make the ilst's first item claim more bytes than the ilst holds.
            val at = indexOf(bytes, "©nam".toByteArray(Charsets.ISO_8859_1)) - 4
            ByteBuffer.wrap(bytes).putInt(at, 10_000)
        }
        val file = write(broken)
        assertFalse(Mp4CoverRemover.removeCovers(file))
        assertArrayEquals(broken, file.readBytes())
    }

    private fun write(bytes: ByteArray) = File(temp.root, "song.m4a").apply { writeBytes(bytes) }

    private fun box(type: String, vararg children: ByteArray): ByteArray {
        val content = ByteArrayOutputStream().apply { children.forEach(::write) }.toByteArray()
        return ByteBuffer.allocate(8 + content.size).putInt(8 + content.size)
            .put(type.toByteArray(Charsets.ISO_8859_1)).put(content).array()
    }

    private fun bytes(vararg values: Int) = ByteArray(values.size) { values[it].toByte() }

    private fun indexOf(haystack: ByteArray, needle: ByteArray): Int =
        (0..haystack.size - needle.size).first { start -> needle.indices.all { haystack[start + it] == needle[it] } }
}
