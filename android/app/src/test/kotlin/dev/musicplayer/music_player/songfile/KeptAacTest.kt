package dev.musicplayer.music_player.songfile

import android.media.MediaCodec
import android.media.MediaCrypto
import android.media.MediaFormat
import android.view.Surface
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.shadows.ShadowMediaCodec

/** With a decoder that gives two channels, whatever the file declares. The packets hold their samples as they are. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [KeptAacTest.StereoFormat::class])
class KeptAacTest {
    @Implements(MediaCodec::class)
    class StereoFormat : ShadowMediaCodec() {
        @Implementation
        override fun getOutputFormat(): MediaFormat = MediaFormat.createAudioFormat("audio/raw", RATE_HZ, 2)
    }

    private class StereoDecoder(private val declaredChannels: Int) : ShadowMediaCodec.CodecConfig.Codec {
        override fun process(input: ByteBuffer, output: ByteBuffer) {
            val samples = input.order(ByteOrder.BIG_ENDIAN).asShortBuffer()
            val sound = output.order(ByteOrder.nativeOrder())
            while (samples.hasRemaining()) samples.get().let { sample -> repeat(2 / declaredChannels) { sound.putShort(sample) } }
            input.position(input.limit())
        }

        override fun onConfigured(format: MediaFormat?, surface: Surface?, crypto: MediaCrypto?, flags: Int) = Unit
    }

    @Before
    @After
    fun clear() = ShadowMediaCodec.clearCodecs()

    private fun silenceFoundFor(channels: Int): Int? {
        val packetBytes = M4aFile.FRAMES_PER_PACKET * 2 * Short.SIZE_BYTES
        val decoder = ShadowMediaCodec.CodecConfig(packetBytes, packetBytes, StereoDecoder(channels))
        ShadowMediaCodec.addDecoder(MediaFormat.MIMETYPE_AUDIO_AAC, decoder)
        val aac = KeptAac(RATE_HZ, channels)
        PacketEncoder("AAC", RATE_HZ, channels, aac) { MadeUpPacketCodec(channels, SILENCE_FRAMES, byteArrayOf(0x12, 0x10)) }.use {
            it.write(EncoderSilence.testSound(channels), EncoderSilence.TEST_FRAMES)
            it.finish()
        }
        return aac.decoded().let { EncoderSilence.framesInFront(it.samples, it.channels) }
    }

    @Test
    fun `the silence of a mono song is found when the decoder gives two channels`() = assertEquals(SILENCE_FRAMES, silenceFoundFor(1))

    @Test
    fun `the silence of a stereo song is found`() = assertEquals(SILENCE_FRAMES, silenceFoundFor(2))

    private companion object {
        const val RATE_HZ = 44_100
        const val SILENCE_FRAMES = 2_112
    }
}
