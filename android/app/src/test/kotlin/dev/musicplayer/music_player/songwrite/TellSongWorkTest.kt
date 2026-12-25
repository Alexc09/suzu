package dev.musicplayer.music_player.songwrite

import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.nio.ByteBuffer
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertThrows
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class TellSongWorkTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val seen = mutableListOf<String>()
    private val users = TellSongWork(SongFileUsers.None) { seen += "again $it" }

    @Test
    fun workStartsAgainBeforeAndAfterTheWriteAlsoWhenItFails() {
        assertEquals(5, users.whileOff(42) { seen += "write"; 5 })
        assertThrows(IOException::class.java) { users.whileOff(43) { throw IOException("full") } }
        assertEquals(listOf("again 42", "write", "again 42", "again 43", "again 43"), seen)
    }

    /** Why a change of the tags alone matters: a bigger cover moves the sound under an open reader. */
    @Test
    fun aReaderThatStaysOnGetsOtherSoundSoItIsToldToStartAgain() {
        val sound = IntArray(10_000) { it }
        fun bytes(tag: Int) = ByteBuffer.allocate(tag + sound.size * Int.SIZE_BYTES).also { all ->
            all.position(tag)
            sound.forEach(all::putInt)
        }.array()
        val song = File(folder.root, "song.mp3").apply { writeBytes(bytes(tag = 400)) }
        FileInputStream(song).use { reader ->
            fun next() = ByteBuffer.wrap(reader.readNBytes(Int.SIZE_BYTES)).int
            reader.skip(400L + 5_000 * Int.SIZE_BYTES)
            assertEquals(5_000, next())
            users.whileOff(42) { FileOutputStream(song).use { it.write(bytes(tag = 4_400)) } }
            assertNotEquals(5_001, next())
        }
        assertEquals(listOf("again 42", "again 42"), seen)
    }
}
