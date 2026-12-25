package dev.musicplayer.music_player.songfile

import android.media.MediaCodecInfo.CodecProfileLevel
import android.media.MediaFormat
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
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

/** A phone with two AAC encoders, of which only the second takes what Suzu asks for. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [AndroidSoundCodecTest.OpenedCodecs::class])
class AndroidSoundCodecTest {
    @Implements(android.media.MediaCodec::class)
    class OpenedCodecs : ShadowMediaCodec() {
        @Implementation
        override fun __constructor__(name: String, nameIsType: Boolean, encoder: Boolean) {
            opened += name
            super.__constructor__(name, nameIsType, encoder)
        }
    }

    @Before
    fun setUp() {
        opened.clear()
        addAacEncoder(HE_ONLY, CodecProfileLevel.AACObjectHE)
        addAacEncoder(LC, CodecProfileLevel.AACObjectLC)
    }

    @After
    fun tearDown() = ShadowMediaCodecList.reset()

    private fun addAacEncoder(name: String, profile: Int) {
        val capabilities = MediaCodecInfoBuilder.CodecCapabilitiesBuilder.newBuilder()
            .setMediaFormat(MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, 44_100, 2))
            .setIsEncoder(true)
            .setProfileLevels(arrayOf(CodecProfileLevel().also { it.profile = profile }))
            .build()
        ShadowMediaCodecList.addCodec(
            MediaCodecInfoBuilder.newBuilder().setName(name).setIsEncoder(true).setCapabilities(capabilities).build(),
        )
    }

    private val format = AacEncoder.formatOf(44_100, 2, 256_000)

    @Test
    fun `the encoder that takes the format is found and opened by its name`() {
        assertEquals(LC, AndroidPhoneCodecs.encoderFor(format))
        AndroidSoundCodec.open(format, AndroidPhoneCodecs.encoderFor(format)).close()
        assertEquals(listOf(LC), opened)
    }

    @Test
    fun `an M4A is made with the encoder that takes its format`() {
        val file = MadeUpFile(room = 1_000_000)
        // Robolectric's encoder gives the samples back without a header, so it can't get further than opening it.
        assertThrows(SongEncodeException::class.java) { AacEncoder.open(file, 44_100, 2, 256_000) }
        assertEquals(listOf(LC), opened)
    }

    @Test
    fun `without a name the phone picks one by the type`() {
        AndroidSoundCodec.open(format).close()
        assertEquals(listOf(MediaFormat.MIMETYPE_AUDIO_AAC), opened)
    }

    @Test
    fun `a format that no encoder takes has no name`() {
        assertNull(AndroidPhoneCodecs.encoderFor(MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_OPUS, 48_000, 2)))
    }

    private companion object {
        const val HE_ONLY = "maker.aac.he.encoder"
        const val LC = "maker.aac.lc.encoder"
        val opened = mutableListOf<String>()
    }
}
