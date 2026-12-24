package dev.musicplayer.music_player.songfile

import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.channels.FileChannel
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class Mp3EncoderTest {
    @get:Rule
    val folder = TemporaryFolder()

    private val path: File by lazy { folder.newFile("song.mp3") }
    private val file: FileChannel by lazy { RandomAccessFile(path, "rw").channel }
    private val library = FakeLibrary()

    @After
    fun closeFile() = file.close()

    /**
     * An "MP3" of one byte per frame, its first sample, after an empty first frame of 3 bytes. The end is
     * one 99, and the first frame then becomes 7, 7, 7.
     */
    private class FakeLibrary(override val isLoaded: Boolean = true) : Mp3EncoderLibrary {
        var failAtWrite = -1
        var infoFrameResult = EMPTY_FRAME.size
        var channels = 0
        var closed = 0
        val writes = ArrayList<Int>()

        override fun open(sampleRate: Int, channels: Int): Long {
            this.channels = channels
            return if (sampleRate == 44_100) HANDLE else 0
        }

        override fun write(handle: Long, samples: FloatArray, firstFrame: Int, frames: Int, out: ByteArray): Int {
            assertEquals(HANDLE, handle)
            if (writes.size == failAtWrite) return -4
            val head = if (writes.isEmpty()) EMPTY_FRAME.size else 0
            EMPTY_FRAME.copyInto(out, endIndex = head)
            for (f in 0 until frames) out[head + f] = samples[(firstFrame + f) * channels].toInt().toByte()
            writes += frames
            return head + frames
        }

        override fun finish(handle: Long, out: ByteArray): Int {
            out[0] = 99
            return 1
        }

        override fun infoFrame(handle: Long, out: ByteArray): Int {
            out.fill(7)
            return infoFrameResult
        }

        override fun close(handle: Long) {
            assertEquals(HANDLE, handle)
            closed++
        }
    }

    private fun encoder(channels: Int = 1) = Mp3Encoder(file, 44_100, channels, library)

    @Test
    fun `writes the pieces, the end, and last the first frame`() {
        encoder(channels = 2).use {
            it.write(floatArrayOf(1f, -1f, 2f, -2f, 50f, 50f), 2) // the third frame is not part of it
            it.write(floatArrayOf(3f, -3f), 1)
            assertArrayEquals(byteArrayOf(0, 0, 0, 1, 2, 3), path.readBytes())
            it.finish()
        }
        assertArrayEquals(byteArrayOf(7, 7, 7, 1, 2, 3, 99), path.readBytes())
        assertEquals(1, library.closed)
    }

    @Test
    fun `starts at the file's position and leaves it behind the MP3`() {
        file.write(ByteBuffer.wrap(byteArrayOf(40, 41)))
        encoder().use {
            it.write(floatArrayOf(1f), 1)
            it.finish()
        }
        assertArrayEquals(byteArrayOf(40, 41, 7, 7, 7, 1, 99), path.readBytes())
        assertEquals(7, file.position())
    }

    @Test
    fun `cuts a long piece into what the library takes`() {
        val samples = FloatArray(10_000) { (it % 100).toFloat() }
        encoder().use {
            it.write(samples, samples.size)
            it.finish()
        }
        assertEquals(listOf(4096, 4096, 1808), library.writes)
        val sound = path.readBytes().drop(EMPTY_FRAME.size).dropLast(1)
        assertEquals(samples.map { it.toInt().toByte() }, sound)
    }

    @Test
    fun `a failure in the middle frees the encoder, and nothing more can be written`() {
        library.failAtWrite = 1
        encoder().use {
            it.write(floatArrayOf(1f), 1)
            assertThrows(SongEncodeException::class.java) { it.write(floatArrayOf(2f), 1) }
            assertEquals(1, library.closed)
            assertThrows(IllegalStateException::class.java) { it.write(floatArrayOf(3f), 1) }
            assertThrows(IllegalStateException::class.java) { it.finish() }
        }
        assertArrayEquals(byteArrayOf(0, 0, 0, 1), path.readBytes())
        assertEquals(1, library.closed)
    }

    @Test
    fun `a file that can't be written frees the encoder`() {
        encoder().use {
            file.close()
            assertThrows(IOException::class.java) { it.write(floatArrayOf(1f), 1) }
            assertEquals(1, library.closed)
        }
        assertEquals(1, library.closed)
    }

    @Test
    fun `a missing first frame is a failure`() {
        library.infoFrameResult = -4
        encoder().use {
            it.write(floatArrayOf(1f), 1)
            assertThrows(SongEncodeException::class.java) { it.finish() }
        }
        assertEquals(1, library.closed)
    }

    @Test
    fun `closing in the middle frees the encoder once`() {
        val encoder = encoder()
        encoder.write(floatArrayOf(1f), 1)
        encoder.close()
        encoder.close()
        assertEquals(1, library.closed)
        assertThrows(IllegalStateException::class.java) { encoder.finish() }
    }

    @Test
    fun `refuses a wrong number of frames and stays usable`() {
        encoder(channels = 2).use {
            for (frames in listOf(0, -1, 2, Int.MAX_VALUE)) {
                assertThrows(IllegalArgumentException::class.java) { it.write(FloatArray(3), frames) }
            }
            it.write(FloatArray(3), 1)
            it.finish()
        }
        assertEquals(listOf(1), library.writes)
    }

    @Test
    fun `refuses a sample rate the library does not take, and a missing library`() {
        assertThrows(SongEncodeException::class.java) { Mp3Encoder(file, 96_000, 2, library) }
        assertThrows(SongEncodeException::class.java) { Mp3Encoder(file, 44_100, 2, FakeLibrary(isLoaded = false)) }
        assertTrue(path.readBytes().isEmpty())
    }

    private companion object {
        const val HANDLE = 5L
        val EMPTY_FRAME = byteArrayOf(0, 0, 0)
    }
}
