package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.sin

/** Which decoders are asked for float, and how false float is caught. */
@OptIn(UnstableApi::class)
class FloatDecoderRuleTest {
    private val saved = mutableListOf<Set<String>>()
    private val rule = FloatDecoderRule(FalseFloatDecoders(load = { emptySet() }, save = { saved.add(it) }))

    private fun flac(encoding: Int) =
        Format.Builder().setSampleMimeType(MimeTypes.AUDIO_FLAC).setPcmEncoding(encoding).build()

    private val hiResFlac = flac(C.ENCODING_PCM_24BIT)

    @Test
    fun `only a hi-res FLAC through Android's own FLAC decoder is asked for float`() {
        assertTrue(rule.asksForFloat("c2.android.flac.decoder", hiResFlac))
        assertTrue(rule.asksForFloat("OMX.google.flac.decoder", hiResFlac))
        assertFalse("claims float, sends 16-bit on a Galaxy S23", rule.asksForFloat("c2.sec.flac.decoder", hiResFlac))
        assertFalse("16-bit FLAC: nothing to keep", rule.asksForFloat("c2.android.flac.decoder", flac(C.ENCODING_PCM_16BIT)))
        val mp3 = Format.Builder().setSampleMimeType(MimeTypes.AUDIO_MPEG).build()
        val aac = Format.Builder().setSampleMimeType(MimeTypes.AUDIO_AAC).build()
        assertFalse(rule.asksForFloat("c2.android.mp3.decoder", mp3))
        assertFalse(rule.asksForFloat("c2.android.aac.decoder", aac))
    }

    @Test
    fun `a hi-res FLAC tries the float decoders first, other songs keep the order`() {
        val decoders = listOf("c2.sec.flac.decoder", "c2.android.flac.decoder", "OMX.google.flac.decoder")
        assertEquals(
            listOf("c2.android.flac.decoder", "OMX.google.flac.decoder", "c2.sec.flac.decoder"),
            rule.withFloatDecodersFirst(decoders, hiResFlac) { it },
        )
        assertEquals(decoders, rule.withFloatDecodersFirst(decoders, flac(C.ENCODING_PCM_16BIT)) { it })
    }

    @Test
    fun `a decoder caught sending false float gets 16-bit from then on, and it is saved`() {
        rule.onFalseFloat("c2.android.flac.decoder")
        assertFalse(rule.asksForFloat("c2.android.flac.decoder", hiResFlac))
        assertEquals(listOf(setOf("c2.android.flac.decoder")), saved)
        assertEquals(
            listOf("OMX.google.flac.decoder", "c2.sec.flac.decoder", "c2.android.flac.decoder"),
            rule.withFloatDecodersFirst(listOf("c2.sec.flac.decoder", "c2.android.flac.decoder", "OMX.google.flac.decoder"), hiResFlac) { it },
        )
        val restarted = FloatDecoderRule(FalseFloatDecoders(load = { saved.last() }, save = {}))
        assertFalse(restarted.asksForFloat("c2.android.flac.decoder", hiResFlac))
    }

    private fun tone(frames: Int) = DoubleArray(frames * 2) { i -> 0.5 * sin(2 * PI * 440.0 * (i / 2) / 48_000) }

    @Test
    fun `real float passes, even at full scale`() {
        val samples = tone(4096) + doubleArrayOf(1.0, -1.0)
        val buffer = ByteBuffer.allocateDirect(samples.size * 4).order(ByteOrder.nativeOrder())
        samples.forEach { buffer.putFloat(it.toFloat()) }
        buffer.flip()
        assertFalse(FloatDecoderRule.isFalseFloat(buffer))
        assertEquals("read without moving", 0, buffer.position())
    }

    @Test
    fun `16-bit sound labelled float is caught`() {
        val samples = tone(4096)
        val buffer = ByteBuffer.allocateDirect(samples.size * 2).order(ByteOrder.nativeOrder())
        samples.forEach { buffer.putShort((it * 32767).toInt().toShort()) }
        buffer.flip()
        assertTrue(FloatDecoderRule.isFalseFloat(buffer))
    }
}
