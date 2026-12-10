package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.audio.AudioProcessorChain
import androidx.media3.common.audio.BaseAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.HiResAudioSink
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.log10
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * The app's sink ([HiResAudioSink], float output on) with the app's chain: a 24-bit song reaches
 * the sound step as float with its low bits, speed and silence skipping still reach the chain, and
 * a 16-bit song reaches it as the same 16-bit bytes as before.
 */
@OptIn(UnstableApi::class)
@RunWith(RobolectricTestRunner::class)
class HiResAudioSinkTest {
    /** Sits just before the sound step: notes what it gets and passes it on. */
    private class Recorder : BaseAudioProcessor() {
        var encoding = C.ENCODING_INVALID
        val bytes = java.io.ByteArrayOutputStream()

        override fun onConfigure(inputAudioFormat: AudioFormat): AudioFormat {
            encoding = inputAudioFormat.encoding
            return inputAudioFormat
        }

        override fun queueInput(inputBuffer: ByteBuffer) {
            val out = replaceOutputBuffer(inputBuffer.remaining())
            val copy = ByteArray(inputBuffer.remaining())
            inputBuffer.get(copy)
            bytes.write(copy)
            out.put(copy).flip()
        }
    }

    private val recorder = Recorder()
    private val sound = SoundAudioProcessor(SoundChainSpec.UNCHANGED)
    private val chain = SoundAudioProcessorChain(sound)
    private var skipSilenceAsked: Boolean? = null

    /** The app's chain with [recorder] put just before the sound step. */
    private val recordingChain = object : AudioProcessorChain by chain {
        override fun getAudioProcessors(): Array<AudioProcessor> {
            val steps = chain.audioProcessors
            return arrayOf(steps[0], steps[1], recorder, steps[2])
        }

        override fun applySkipSilenceEnabled(skipSilenceEnabled: Boolean): Boolean {
            skipSilenceAsked = skipSilenceEnabled
            return chain.applySkipSilenceEnabled(skipSilenceEnabled)
        }
    }

    private val sink = HiResAudioSink.Builder(ApplicationProvider.getApplicationContext())
        .setEnableFloatOutput(true)
        .setAudioProcessorChain(recordingChain)
        .build()

    private fun play(format: Format, data: ByteArray) {
        sink.configure(AudioSink.AudioSinkConfig.Builder(format).build())
        sink.play()
        val frameBytes = data.size / (RATE * SECONDS)
        var at = 0
        var timeUs = 0L
        var stuck = 0
        while (at < data.size) {
            val size = minOf(4096 * frameBytes, data.size - at)
            val buffer = ByteBuffer.allocateDirect(size).order(ByteOrder.nativeOrder()).put(data, at, size)
            buffer.flip()
            while (!sink.handleBuffer(buffer, timeUs, 1)) check(++stuck < 100_000) { "the sink took no more sound" }
            at += size
            timeUs += size / frameBytes * 1_000_000L / RATE
        }
        sink.playToEndOfStream()
    }

    private fun hiResFormat(encoderDelay: Int = 0) = Format.Builder()
        .setSampleMimeType(MimeTypes.AUDIO_RAW)
        .setPcmEncoding(C.ENCODING_PCM_24BIT)
        .setChannelCount(2)
        .setSampleRate(RATE)
        .setEncoderDelay(encoderDelay)
        .build()

    /** 1 kHz at −20 dBFS with 5 kHz at −120 dBFS under it (far below one 16-bit step), as 24-bit. */
    private fun quietToneSong(): Pair<IntArray, ByteArray> {
        val frames = RATE * SECONDS
        val values = IntArray(frames) { frame ->
            val t = frame.toDouble() / RATE
            ((0.1 * sin(2 * PI * 1000 * t) + 1e-6 * sin(2 * PI * QUIET_HZ * t)) * FULL_24).roundToInt()
        }
        val bytes = ByteArray(frames * 2 * 3)
        for (frame in 0 until frames) {
            for (channel in 0 until 2) {
                val at = (frame * 2 + channel) * 3
                val v = values[frame]
                bytes[at] = v.toByte(); bytes[at + 1] = (v shr 8).toByte(); bytes[at + 2] = (v shr 16).toByte()
            }
        }
        return values to bytes
    }

    private fun recordedFloats(): FloatArray {
        val buffer = ByteBuffer.wrap(recorder.bytes.toByteArray()).order(ByteOrder.nativeOrder())
        return FloatArray(buffer.remaining() / 4) { buffer.float }
    }

    /** Level in dBFS of [hz] in channel 0 (a Goertzel filter over the whole sound). */
    private fun levelDb(samples: FloatArray, hz: Double): Double {
        val n = samples.size / 2
        val w = 2 * PI * hz / RATE
        var s1 = 0.0
        var s2 = 0.0
        for (i in 0 until n) {
            val window = 0.5 - 0.5 * cos(2 * PI * i / n)
            val s = samples[i * 2] * window + 2 * cos(w) * s1 - s2
            s2 = s1; s1 = s
        }
        val power = s1 * s1 + s2 * s2 - 2 * cos(w) * s1 * s2
        return 20 * log10(sqrt(power) * 4 / n)
    }

    @Test
    fun `a 24-bit song reaches the sound step as float, with its -120 dBFS tone`() {
        val (values, bytes) = quietToneSong()
        play(hiResFormat(), bytes)
        assertEquals(C.ENCODING_PCM_FLOAT, recorder.encoding)
        val got = recordedFloats()
        assertEquals(values.size * 2, got.size)
        for (frame in values.indices step 997) assertEquals(values[frame] / FULL_24, got[frame * 2].toDouble(), 0.0)
        val fractional = got.count { abs(it * 32768 - (it * 32768).roundToInt()) > 1e-3 }
        assertTrue("$fractional of ${got.size} samples between 16-bit steps", fractional > got.size * 9 / 10)
        val quiet = levelDb(got, QUIET_HZ)
        assertEquals("the quiet tone's level", -120.0, quiet, 3.0)
        assertTrue("the quiet tone stands out", quiet - levelDb(got, QUIET_HZ + 300) >= 15)
    }

    @Test
    fun `gapless trimming still cuts a 24-bit song's start`() {
        val (values, bytes) = quietToneSong()
        play(hiResFormat(encoderDelay = 576), bytes)
        val got = recordedFloats()
        assertEquals((values.size - 576) * 2, got.size)
        assertEquals(values[576] / FULL_24, got[0].toDouble(), 0.0)
    }

    @Test
    fun `speed, pitch and skip silence reach the chain for a 24-bit song`() {
        sink.playbackParameters = PlaybackParameters(1.5f, 0.9f)
        sink.skipSilenceEnabled = true
        val (_, bytes) = quietToneSong()
        play(hiResFormat(), bytes)
        assertEquals(1.5f, sink.playbackParameters.speed)
        assertEquals(1.5f, sound.speedInSoundStep)
        assertEquals(true, skipSilenceAsked)
        val got = recordedFloats()
        // Sonic at 1.5x: two thirds as many frames reach the sound step.
        assertEquals(RATE * SECONDS / 1.5, got.size / 2.0, RATE * 0.05)
    }

    @Test
    fun `a 16-bit song reaches the sound step as the same 16-bit bytes as before`() {
        val frames = RATE * SECONDS
        val data = ByteBuffer.allocate(frames * 4).order(ByteOrder.nativeOrder())
        repeat(frames) { frame ->
            val v = (8000 * sin(2 * PI * 440.0 * frame / RATE)).toInt().toShort()
            data.putShort(v).putShort((-v).toShort())
        }
        val format = Format.Builder().setSampleMimeType(MimeTypes.AUDIO_RAW).setPcmEncoding(C.ENCODING_PCM_16BIT)
            .setChannelCount(2).setSampleRate(RATE).build()
        play(format, data.array())
        assertEquals(C.ENCODING_PCM_16BIT, recorder.encoding)
        assertArrayEquals(data.array(), recorder.bytes.toByteArray())
    }

    private companion object {
        const val RATE = 96_000
        const val SECONDS = 2
        const val QUIET_HZ = 5000.0
        const val FULL_24 = 8_388_608.0
    }
}
