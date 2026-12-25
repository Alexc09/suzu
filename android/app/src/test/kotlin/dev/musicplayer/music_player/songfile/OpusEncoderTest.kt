package dev.musicplayer.music_player.songfile

import android.media.MediaFormat
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.shadows.MediaCodecInfoBuilder
import org.robolectric.shadows.ShadowMediaCodec
import org.robolectric.shadows.ShadowMediaCodecList

/** How the phone's Opus encoder is found and asked. The sound itself needs a phone: OpusEncoderOnDeviceTest. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [OpusEncoderTest.OpenedCodecs::class])
class OpusEncoderTest {
    @Implements(android.media.MediaCodec::class)
    class OpenedCodecs : ShadowMediaCodec() {
        @Implementation
        override fun __constructor__(name: String, nameIsType: Boolean, encoder: Boolean) {
            opened += name
            super.__constructor__(name, nameIsType, encoder)
        }
    }

    @Before
    fun setUp() = opened.clear()

    @After
    fun tearDown() = ShadowMediaCodecList.reset()

    private fun addOpusEncoder() {
        val capabilities = MediaCodecInfoBuilder.CodecCapabilitiesBuilder.newBuilder()
            .setMediaFormat(MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_OPUS, 48_000, 2))
            .setIsEncoder(true)
            .build()
        ShadowMediaCodecList.addCodec(
            MediaCodecInfoBuilder.newBuilder().setName(ENCODER).setIsEncoder(true).setCapabilities(capabilities).build(),
        )
    }

    private fun open() = OpusEncoder.open(MadeUpFile(room = 1_000_000), channels = 2, bitsPerSecond = 192_000)

    @Test
    fun `the phone's encoder is opened by its name`() {
        addOpusEncoder()
        assertTrue(AndroidPhoneCodecs.canEncodeOpus(2, 192_000))
        open().close()
        assertEquals(listOf(ENCODER), opened)
    }

    @Test
    fun `a phone without an Opus encoder says so before anything is opened`() {
        assertFalse(AndroidPhoneCodecs.canEncodeOpus(2, 192_000))
        val error = assertThrows(SongEncodeException::class.java) { open() }
        assertEquals(SongEncodeException.Reason.NO_ENCODER, error.reason)
        assertEquals(emptyList<String>(), opened)
    }

    @Test
    fun `the encoder is asked for 48 kHz with the channels and the bit rate`() {
        val format = OpusEncoder.formatOf(channels = 1, bitsPerSecond = 96_000)
        assertEquals("audio/opus", format.getString(MediaFormat.KEY_MIME))
        assertEquals(
            listOf(48_000, 1, 96_000),
            listOf(MediaFormat.KEY_SAMPLE_RATE, MediaFormat.KEY_CHANNEL_COUNT, MediaFormat.KEY_BIT_RATE).map(format::getInteger),
        )
    }

    private companion object {
        const val ENCODER = "maker.opus.encoder"
        val opened = mutableListOf<String>()
    }
}
