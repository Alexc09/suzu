package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.SilenceSkippingAudioProcessor
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/** Skip silence on float sound: the same cuts as Media3's 16-bit step, and 16-bit sound as before. */
@OptIn(UnstableApi::class)
class FloatSilenceSkippingTest {
    private val rate = 48_000
    private val channels = 2

    /** Made-up music: 0.5 s of tone, then 1 s of near silence, three times, in 16-bit steps. */
    private val song: ShortArray = run {
        val frames = 3 * (rate / 2 + rate)
        ShortArray(frames * channels) { i ->
            val frame = i / channels
            val inTone = frame % (rate / 2 + rate) < rate / 2
            if (inTone) (8000 * sin(2 * PI * 440.0 * frame / rate)).toInt().toShort() else (frame % 7 - 3).toShort()
        }
    }

    /** Runs [samples] in 1152-frame blocks through [processor] and returns its output bytes. */
    private fun run(processor: BaseAudioProcessor, encoding: Int): ByteArray {
        processor.configure(AudioFormat(rate, channels, encoding))
        processor.flush(AudioProcessor.StreamMetadata.DEFAULT)
        val out = java.io.ByteArrayOutputStream()
        fun take() {
            val o = processor.output
            val bytes = ByteArray(o.remaining()); o.get(bytes); out.write(bytes)
        }
        val bytesPerSample = if (encoding == C.ENCODING_PCM_FLOAT) 4 else 2
        val samplesPerBlock = 1152 * channels
        var start = 0
        while (start < song.size) {
            val end = minOf(song.size, start + samplesPerBlock)
            val block = ByteBuffer.allocateDirect((end - start) * bytesPerSample).order(ByteOrder.nativeOrder())
            for (i in start until end) {
                if (encoding == C.ENCODING_PCM_FLOAT) block.putFloat(song[i] / 32768f) else block.putShort(song[i])
            }
            block.flip()
            while (block.hasRemaining()) {
                processor.queueInput(block)
                take()
            }
            take()
            start = end
        }
        processor.queueEndOfStream()
        while (!processor.isEnded) take()
        return out.toByteArray()
    }

    @Test
    fun `16-bit sound comes out byte for byte as from Media3's own step`() {
        val media3 = SilenceSkippingAudioProcessor().apply { setEnabled(true) }
        val ours = FloatSilenceSkippingAudioProcessor().apply { setEnabled(true) }
        val expected = run(media3, C.ENCODING_PCM_16BIT)
        val actual = run(ours, C.ENCODING_PCM_16BIT)
        assertTrue("silence was skipped", expected.size < song.size * 2)
        assertArrayEquals(expected, actual)
        assertEquals(media3.skippedFrames, ours.skippedFrames)
    }

    @Test
    fun `float sound loses the same silence, with the same fades`() {
        val sixteen = FloatSilenceSkippingAudioProcessor().apply { setEnabled(true) }
        val float = FloatSilenceSkippingAudioProcessor().apply { setEnabled(true) }
        val sixteenOut = ByteBuffer.wrap(run(sixteen, C.ENCODING_PCM_16BIT)).order(ByteOrder.nativeOrder())
        val floatOut = ByteBuffer.wrap(run(float, C.ENCODING_PCM_FLOAT)).order(ByteOrder.nativeOrder())
        assertEquals(sixteen.skippedFrames, float.skippedFrames)
        assertEquals(sixteenOut.remaining() / 2, floatOut.remaining() / 4)
        var worst = 0.0
        while (sixteenOut.hasRemaining()) worst = maxOf(worst, abs(sixteenOut.short / 32768.0 - floatOut.float))
        // 16-bit fades round down to whole steps; float keeps the fraction.
        assertTrue("largest difference $worst", worst <= 1.0 / 32768)
    }

    @Test
    fun `off, float sound passes untouched`() {
        val off = FloatSilenceSkippingAudioProcessor()
        off.configure(AudioFormat(rate, channels, C.ENCODING_PCM_FLOAT))
        off.flush(AudioProcessor.StreamMetadata.DEFAULT)
        assertTrue("an inactive step is left out of the pipeline", !off.isActive)
    }
}
