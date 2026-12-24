package dev.musicplayer.music_player.analysis

import android.media.MediaCodec
import android.media.MediaFormat
import android.net.Uri
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.shadows.ShadowMediaCodec
import org.robolectric.shadows.ShadowMediaExtractor
import org.robolectric.shadows.util.DataSource

/** A decoder that takes nothing and gives nothing. Its waits take no time. */
@Implements(MediaCodec::class)
class HungMediaCodec : ShadowMediaCodec() {
    @Implementation
    override fun native_dequeueInputBuffer(timeoutUs: Long): Int = MediaCodec.INFO_TRY_AGAIN_LATER

    @Implementation
    override fun native_dequeueOutputBuffer(info: MediaCodec.BufferInfo, timeoutUs: Long): Int = MediaCodec.INFO_TRY_AGAIN_LATER
}

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [HungMediaCodec::class])
class MediaCodecReaderTest {
    private var questions = 0
    private val reader = MediaCodecReader(RuntimeEnvironment.getApplication()) { extractor, _ -> extractor.setDataSource(SONG) }

    @Before
    fun setUp() {
        ShadowMediaExtractor.addTrack(DataSource.toDataSource(SONG), MediaFormat.createAudioFormat("audio/flac", 44_100, 2), ByteArray(100))
    }

    @After
    fun tearDown() = ShadowMediaExtractor.reset()

    private fun errorOf(givesUpWhenHung: Boolean, stopsAt: Int) = assertThrows(AudioDecodeException::class.java) {
        reader.read(Uri.EMPTY, isStopped = { ++questions >= stopsAt }, givesUpWhenHung = givesUpWhenHung) { true }
    }.message

    @Test
    fun `a decoder that hangs is given up after 1000 waits of 10 ms, if asked for`() {
        assertEquals("The decoder hangs", errorOf(givesUpWhenHung = true, stopsAt = 5_000))
        assertEquals(1_000, questions)
    }

    @Test
    fun `the song analysis waits on, until it is stopped`() {
        assertEquals("Stopped", errorOf(givesUpWhenHung = false, stopsAt = 5_000))
        assertEquals(5_000, questions)
    }

    @Test
    fun `a decoder that hangs can be stopped`() {
        assertEquals("Stopped", errorOf(givesUpWhenHung = true, stopsAt = 3))
    }

    private companion object {
        const val SONG = "made-up-song"
    }
}
