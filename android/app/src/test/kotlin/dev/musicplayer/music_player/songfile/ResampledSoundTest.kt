package dev.musicplayer.music_player.songfile

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.log10
import kotlin.math.sin
import kotlin.math.sqrt

/** Sines from a low rate to the one of an MP3. */
class ResampledSoundTest {
    private val ratePairs = listOf(22_050 to 44_100, 24_000 to 48_000, 11_025 to 44_100, 16_000 to 48_000)

    private fun resampled(samples: FloatArray, fromHz: Int, toHz: Int, channels: Int = 1, framesPerPiece: Int = 1_152): CollectingSink {
        val sink = CollectingSink()
        ResampledSound(SongFileSounds.songOf(samples, channels, fromHz, framesPerPiece)) { toHz }.read { piece ->
            if (sink.channels == 0) sink.start(piece.sampleRateHz, piece.channels)
            sink.write(piece.samples, piece.frames)
        }
        return sink
    }

    private fun sine(toneHz: Double, rateHz: Int, frames: Int) = FloatArray(frames) { (AMPLITUDE * sin(2 * PI * toneHz * it / rateHz)).toFloat() }

    /** The level of the tone, and the level of all that is not the tone, in dB of the sine that went in. */
    private fun measure(samples: FloatArray, toneHz: Double, rateHz: Int): Pair<Double, Double> {
        // The best fitting a·sin + b·cos, away from the song's two ends.
        val frames = samples.size / 10 until samples.size * 9 / 10
        var ss = 0.0; var cc = 0.0; var sc = 0.0; var xs = 0.0; var xc = 0.0
        for (i in frames) {
            val s = sin(2 * PI * toneHz * i / rateHz)
            val c = cos(2 * PI * toneHz * i / rateHz)
            ss += s * s; cc += c * c; sc += s * c; xs += samples[i] * s; xc += samples[i] * c
        }
        val a = (xs * cc - xc * sc) / (ss * cc - sc * sc)
        val b = (xc * ss - xs * sc) / (ss * cc - sc * sc)
        val rest = frames.sumOf { i ->
            val left = samples[i] - a * sin(2 * PI * toneHz * i / rateHz) - b * cos(2 * PI * toneHz * i / rateHz)
            left * left
        }
        val restAmplitude = sqrt(2 * rest / frames.count())
        return decibels(hypot(a, b)) to decibels(restAmplitude)
    }

    private fun decibels(amplitude: Double) = 20 * log10(amplitude / AMPLITUDE)

    @Test
    fun `tones keep their level and nothing is mirrored`() {
        for ((fromHz, toHz) in ratePairs) {
            for (part in listOf(0.01, 0.25, 0.5, 0.75, 0.9, 0.95, 0.99)) {
                val toneHz = part * fromHz / 2
                val (toneDb, restDb) = measure(resampled(sine(toneHz, fromHz, fromHz / 2), fromHz, toHz).samples, toneHz, toHz)
                val name = "$fromHz to $toHz Hz, tone at $part of the old limit: %.4f dB, the rest %.1f dB".format(toneDb, restDb)
                println(name)
                if (part <= 0.9) assertTrue(name, abs(toneDb) < 0.1)
                assertTrue(name, restDb < -80)
            }
        }
    }

    @Test
    fun `the length is exact`() {
        for ((fromHz, toHz) in ratePairs) for (frames in listOf(1, 100, 4_096, 10_007)) {
            assertEquals("$frames frames, $fromHz to $toHz", frames * (toHz / fromHz), resampled(FloatArray(frames) { 0.1f }, fromHz, toHz).frames)
        }
    }

    @Test
    fun `pieces of any size give the same samples, each channel its own`() {
        for ((fromHz, toHz) in ratePairs) {
            val song = SongFileSounds.stereoSong(0.7, fromHz)
            val whole = resampled(song, fromHz, toHz, channels = 2, framesPerPiece = song.size / 2).samples
            for (framesPerPiece in listOf(1, 7, 1_152, 4_096, 5_000)) {
                assertArrayEquals("$framesPerPiece", whole, resampled(song, fromHz, toHz, channels = 2, framesPerPiece = framesPerPiece).samples, 0f)
            }
            for (channel in 0..1) {
                val alone = resampled(FloatArray(song.size / 2) { song[2 * it + channel] }, fromHz, toHz).samples
                assertArrayEquals(alone, FloatArray(whole.size / 2) { whole[2 * it + channel] }, 0f)
            }
        }
    }

    @Test
    fun `at the same rate the pieces pass as they are`() {
        val piece = SoundPiece(FloatArray(20), 10, 2, 44_100)
        ResampledSound({ onPiece -> onPiece(piece) }) { it }.read { assertSame(piece, it) }
    }

    private companion object {
        const val AMPLITUDE = 0.5
    }
}
