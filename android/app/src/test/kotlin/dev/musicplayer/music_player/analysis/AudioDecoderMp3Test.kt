package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class AudioDecoderMp3Test {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val uri = Uri.parse("content://song/1")

    /** A stereo MP3 of [frames] frames where left = n and right = -n/2 (or that fails at read [failAt]). */
    private inner class FakeStream(private val frames: Int, private val failAt: Int? = null) : Mp3Stream {
        override val sampleRate = 48_000
        override val channels = 2
        override val declaredFrames: Long? = frames.toLong()
        var sent = 0
        var reads = 0
        var closed = false

        override fun read(out: FloatArray, maxFrames: Int): Int {
            if (reads++ == failAt) throw AudioDecodeException("broken frame")
            val count = minOf(maxFrames, frames - sent)
            for (f in 0 until count) {
                out[2 * f] = (sent + f).toFloat()
                out[2 * f + 1] = -(sent + f) / 2f
            }
            sent += count
            return count
        }

        override fun close() {
            closed = true
        }
    }

    /** Records what reaches the callbacks, and whether MediaCodec was asked. */
    private inner class Recording(mp3: Mp3Opener?) : AudioDecoder(context, mp3) {
        var mediaCodecCalls = 0
        var format: DecodedFormat? = null
        val mono = ArrayList<Float>()
        var interleavedFrames = 0

        override fun decodeWithMediaCodec(
            uri: Uri,
            onFormat: (DecodedFormat) -> Unit,
            onMono: (FloatArray, Int) -> Unit,
            onInterleaved: InterleavedChunk?,
        ): Int {
            mediaCodecCalls++
            return 44_100
        }

        fun run(): Int = decode(
            uri,
            onFormat = { format = it },
            onMono = { chunk, count -> for (i in 0 until count) mono.add(chunk[i]) },
            onInterleaved = { _, frames, channels ->
                assertEquals(2, channels)
                interleavedFrames += frames
            },
        )
    }

    @Test
    fun anMp3DecodesInTheAppAndMixesItsChannels() {
        val stream = FakeStream(frames = 10_000)
        val decoder = Recording { stream }

        assertEquals(48_000, decoder.run())

        assertEquals(0, decoder.mediaCodecCalls)
        assertEquals(DecodedFormat(48_000, 10_000L), decoder.format)
        assertEquals(10_000, decoder.mono.size)
        assertEquals(10_000, decoder.interleavedFrames)
        // (n + -n/2) / 2 = n/4
        assertArrayEquals(floatArrayOf(0f, 0.25f, 0.5f), decoder.mono.take(3).toFloatArray(), 0f)
        assertEquals(9_999 / 4f, decoder.mono.last(), 0f)
        assertTrue(stream.closed)
    }

    @Test
    fun aSongTheMp3DecoderDoesNotOpenGoesToMediaCodec() {
        val decoder = Recording { null }

        assertEquals(44_100, decoder.run())
        assertEquals(1, decoder.mediaCodecCalls)
    }

    @Test
    fun anOpenerThatThrowsFallsBackToMediaCodec() {
        val decoder = Recording { throw IllegalStateException("no file descriptor") }

        decoder.run()
        assertEquals(1, decoder.mediaCodecCalls)
    }

    @Test
    fun aFailureBeforeAnyAudioFallsBackToMediaCodec() {
        val stream = FakeStream(frames = 10_000, failAt = 0)
        val decoder = Recording { stream }

        decoder.run()

        assertEquals(1, decoder.mediaCodecCalls)
        assertEquals(null, decoder.format)
        assertTrue(stream.closed)
    }

    @Test
    fun aFailureMidSongIsADecodeErrorNotASecondDecode() {
        val stream = FakeStream(frames = 100_000, failAt = 3)
        val decoder = Recording { stream }

        assertThrows(AudioDecodeException::class.java) { decoder.run() }

        assertEquals(0, decoder.mediaCodecCalls)
        assertTrue(stream.closed)
    }
}
