package dev.musicplayer.music_player.sound

import android.net.Uri
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.time.Duration
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.concurrent.thread
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.shadows.ShadowSystemClock

/** Reads made-up MP3 files (silent frames) through Media3's own extractors. */
@RunWith(RobolectricTestRunner::class)
class ReplayGainReaderTest {
    @get:Rule
    val folder = TemporaryFolder()
    private val reader = Media3ReplayGainReader(RuntimeEnvironment.getApplication())

    @Test
    fun readsTheTrackGainOfAFileThatDoesNotPlay() {
        assertEquals(-7.32, read(mp3(tag = "replaygain_track_gain" to "-7.32 dB"))!!, 0.0)
    }

    @Test
    fun aFileWithoutTheTagHasNoGain() {
        assertNull(read(mp3(tag = "mood" to "calm")))
        assertNull(read(mp3(tag = null)))
    }

    @Test
    fun aMissingFileThrowsAtOnce() {
        // Media3 looks for a failure in a delayed message, and Robolectric's clock stands still.
        val isDone = AtomicBoolean()
        val clock = thread {
            while (!isDone.get()) {
                ShadowSystemClock.advanceBy(Duration.ofMillis(100))
                Thread.sleep(1)
            }
        }
        val error = try {
            assertThrows(IOException::class.java) { read(File(folder.root, "gone.mp3")) }
        } finally {
            isDone.set(true)
            clock.join()
        }
        assertTrue("$error", generateSequence<Throwable>(error) { it.cause }.any { it is FileNotFoundException })
    }

    private fun read(file: File): Double? = runBlocking { reader.trackGainDb(Uri.fromFile(file)) }

    private fun mp3(tag: Pair<String, String>?): File {
        val bytes = ByteArrayOutputStream()
        if (tag != null) {
            val text = byteArrayOf(0) + tag.first.toByteArray() + byteArrayOf(0) + tag.second.toByteArray()
            val frame = "TXXX".toByteArray() + byteArrayOf(0, 0, 0, text.size.toByte(), 0, 0) + text
            bytes.write("ID3".toByteArray() + byteArrayOf(3, 0, 0, 0, 0, 0, frame.size.toByte()) + frame)
        }
        repeat(FRAME_COUNT) {
            bytes.write(FRAME_HEADER + ByteArray(FRAME_BYTES - FRAME_HEADER.size))
        }
        return folder.newFile().apply { writeBytes(bytes.toByteArray()) }
    }

    private companion object {
        /** MPEG-1 layer 3, 128 kbit/s, 44.1 kHz, stereo. */
        val FRAME_HEADER = byteArrayOf(0xFF.toByte(), 0xFB.toByte(), 0x90.toByte(), 0)
        const val FRAME_BYTES = 417
        const val FRAME_COUNT = 50
    }
}
