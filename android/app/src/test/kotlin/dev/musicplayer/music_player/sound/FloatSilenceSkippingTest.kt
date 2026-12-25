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
import kotlin.math.pow
import kotlin.math.sin

/** Skip silence on float sound: the same cuts as Media3's 16-bit step, and 16-bit sound as before. */
@OptIn(UnstableApi::class)
class FloatSilenceSkippingTest {
    private val rate = 48_000
    private val channels = 2

    /** Made-up music: 0.5 s of tone, then 1 s of near silence, three times, in 16-bit steps. */
    private val song: FloatArray = run {
        val frames = 3 * (rate / 2 + rate)
        FloatArray(frames * channels) { i ->
            val frame = i / channels
            val inTone = frame % (rate / 2 + rate) < rate / 2
            (if (inTone) (8000 * sin(2 * PI * 440.0 * frame / rate)).toInt() else frame % 7 - 3) / 32768f
        }
    }

    /** Runs [song] in 1152-frame blocks through [processor] and returns its output bytes. */
    private fun run(processor: BaseAudioProcessor, encoding: Int, song: FloatArray = this.song, rate: Int = this.rate): ByteArray {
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
                if (encoding == C.ENCODING_PCM_FLOAT) block.putFloat(song[i]) else block.putShort((song[i] * 32768).toInt().toShort())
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
    fun `at every sample rate the sound after a skip comes back evenly`() {
        val quiet = 20 / 32768f
        for (rate in listOf(44_100, 48_000, 96_000, 192_000, 384_000)) {
            val song = FloatArray((3.5 * rate).toInt() * channels) { if (it / channels < 3 * rate) quiet else 0.25f }
            val ours = SkippedSilence.newProcessor().apply { setEnabled(true) }
            val out = ByteBuffer.wrap(run(ours, C.ENCODING_PCM_FLOAT, song, rate)).order(ByteOrder.nativeOrder()).asFloatBuffer()
            val left = List(out.remaining() / channels) { out[it * channels] }
            val music = left.indexOfFirst { it > 0.2f }
            val shares = left.subList(music - rate * 2 / 5, music).map { it / quiet }
            assertTrue("$rate Hz never gets softer", shares.zipWithNext().all { (one, next) -> next >= one - 1e-4f })
            assertTrue("$rate Hz: from ${shares.first()} to ${shares.last()}", shares.first() in 0.1f..0.35f && shares.last() > 0.95f)
        }
    }

    /** A quiet tone of [seconds] with peaks at [dbfs], between two loud ones, through the app's own step: the seconds left out. */
    private fun skippedSeconds(encoding: Int, dbfs: Double, seconds: Double): Double {
        val ours = SkippedSilence.newProcessor().apply { setEnabled(true) }
        val quiet = 10.0.pow(dbfs / 20)
        val frames = ((1 + seconds) * rate).toInt()
        run(ours, encoding, FloatArray(frames * channels) { i ->
            val second = i / channels / rate.toDouble()
            val loudness = if (second < 0.5 || second >= 0.5 + seconds) 0.25 else quiet
            (loudness * sin(2 * PI * 440.0 * second)).toFloat()
        })
        return ours.skippedFrames / rate.toDouble()
    }

    @Test
    fun `the app's step leaves out only what is under -60 dBFS, in 16-bit and float sound`() {
        for (encoding in listOf(C.ENCODING_PCM_16BIT, C.ENCODING_PCM_FLOAT)) {
            for (dbfs in listOf(-32.0, -50.0, -59.0)) assertEquals("$dbfs dBFS", 0.0, skippedSeconds(encoding, dbfs, 5.0), 0.0)
            for (dbfs in listOf(-61.0, -90.0)) assertEquals("$dbfs dBFS", 4.0, skippedSeconds(encoding, dbfs, 5.0), 0.01)
        }
    }

    @Test
    fun `the app's step leaves a rest under 1 s whole, and 1 s of every longer one`() {
        for (encoding in listOf(C.ENCODING_PCM_16BIT, C.ENCODING_PCM_FLOAT)) {
            for ((rest, skipped) in listOf(0.25 to 0.0, 0.95 to 0.0, 1.2 to 0.2, 2.0 to 1.0, 40.0 to 39.0)) {
                assertEquals("$rest s", skipped, skippedSeconds(encoding, -90.0, rest), 0.01)
            }
        }
    }

    @Test
    fun `off, float sound passes untouched`() {
        val off = FloatSilenceSkippingAudioProcessor()
        off.configure(AudioFormat(rate, channels, C.ENCODING_PCM_FLOAT))
        off.flush(AudioProcessor.StreamMetadata.DEFAULT)
        assertTrue("an inactive step is left out of the pipeline", !off.isActive)
    }
}
