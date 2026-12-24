package dev.musicplayer.music_player.songfile

import android.net.Uri
import android.os.Build
import android.util.Log
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.trim.FlacLayout
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import kotlin.math.PI
import kotlin.math.sin
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Writes made-up sound with the phone's own FLAC encoder and reads it back with its decoder. The log has the times. */
@RunWith(AndroidJUnit4::class)
class FlacEncoderOnDeviceTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext

    /** Android 7 to 8.1's encoder never gives its last frame back; there the writer only has a clear error. */
    private fun assumeEncoderGivesAll() = assumeTrue(Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)

    /** Another tone in each ear, loud enough that a missing or doubled piece shows. */
    private fun soundOf(frames: Int, channels: Int, rateHz: Int) = FloatArray(frames * channels) { i ->
        (0.4 * sin(2 * PI * (if (i % channels == 0) 440.0 else 610.0) * (i / channels) / rateHz)).toFloat()
    }

    private fun withFlac(sound: FloatArray, channels: Int, rateHz: Int, bits: SampleBits, check: (File) -> Unit) {
        val path = File(context.cacheDir, "flac-encoder-test.flac")
        path.delete()
        try {
            val startedNs = System.nanoTime()
            RandomAccessFile(path, "rw").use { file ->
                FlacEncoder(file.channel, rateHz, channels, bits).use { encoder ->
                    for (from in sound.indices step PIECE_FRAMES * channels) {
                        val piece = sound.copyOfRange(from, minOf(sound.size, from + PIECE_FRAMES * channels))
                        encoder.write(piece, piece.size / channels)
                    }
                    encoder.finish()
                }
            }
            val seconds = sound.size / channels / rateHz
            Log.i("FlacEncoder", "$seconds s, $rateHz Hz, $channels ch, $bits: ${(System.nanoTime() - startedNs) / 1_000_000} ms, ${path.length()} bytes")
            check(path)
        } finally {
            path.delete()
        }
    }

    private fun assertLength(path: File, frames: Int, bits: SampleBits) {
        val layout = FlacLayout.read(ByteBuffer.wrap(path.readBytes()))
        assertEquals(frames.toLong(), layout.sampleCount)
        assertEquals(frames.toLong(), layout.metadata.declaredSamples)
        assertEquals(bits.count, layout.metadata.bitsPerSample)
    }

    @Test
    fun every16BitSampleComesBack() {
        assumeEncoderGivesAll()
        for (rateHz in listOf(44_100, 48_000, 96_000)) for (channels in 1..2) {
            val frames = 3 * rateHz + 123
            val sound = soundOf(frames, channels, rateHz)
            withFlac(sound, channels, rateHz, SampleBits.SIXTEEN) { path ->
                assertLength(path, frames, SampleBits.SIXTEEN)
                val decoded = IntArray(sound.size)
                var count = 0
                AudioDecoder(context).decode(Uri.fromFile(path), onFormat = { assertEquals(rateHz, it.sampleRate) }, onMono = { _, _ -> }) { samples, given, _ ->
                    for (i in 0 until given * channels) decoded[count++] = (samples[i] * SampleBits.SIXTEEN.fullScale).toInt()
                }
                assertEquals(sound.size, count)
                assertArrayEquals(IntArray(sound.size).also { Dither(SampleBits.SIXTEEN).round(sound, 0, sound.size, it) }, decoded)
            }
        }
    }

    /** The app's decoder gives only 16 bits of it, so this checks the file, not the samples. */
    @Test
    fun a24BitFileIsWhole() {
        assumeTrue(Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
        val frames = 3 * 96_000 + 123
        withFlac(soundOf(frames, 2, 96_000), 2, 96_000, SampleBits.TWENTY_FOUR) { assertLength(it, frames, SampleBits.TWENTY_FOUR) }
    }

    @Test
    fun veryShortSoundsKeepTheirLength() {
        assumeEncoderGivesAll()
        for (frames in listOf(1, 1_152, 4_096, 4_097)) {
            withFlac(soundOf(frames, 2, 44_100), 2, 44_100, SampleBits.SIXTEEN) { assertLength(it, frames, SampleBits.SIXTEEN) }
        }
    }

    /** For the time in the log: five minutes, as a usual song. */
    @Test
    fun aWholeSong() {
        assumeEncoderGivesAll()
        val frames = 300 * 44_100
        withFlac(soundOf(frames, 2, 44_100), 2, 44_100, SampleBits.SIXTEEN) { assertLength(it, frames, SampleBits.SIXTEEN) }
    }

    private companion object {
        const val PIECE_FRAMES = 4_096
    }
}
