package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.songfile.SongFileSounds.RATE_HZ
import dev.musicplayer.music_player.songfile.SongFileSounds.songOf
import dev.musicplayer.music_player.songfile.SongFileSounds.stereoSong
import dev.musicplayer.music_player.sound.EffectTargets
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.CancellationException
import java.util.concurrent.TimeUnit
import kotlin.math.abs

/** A saved song rings out, and saving can be stopped at any point. */
class SongFileEndTest {
    private val engine = EchoEngine()

    // 0.1 s of one level. EchoEngine halves each echo: the 6th is the last one over 0.001 (0.05 / 32).
    private val click = FloatArray(RATE_HZ / 10 * 2) { 0.05f }
    private val clickFrames = click.size / 2

    private fun soundOf(targets: EffectTargets, bpm: Double) = SongFileSound(targets, PlaybackParameters.DEFAULT, bpm)

    private fun save(sound: SongFileSound, song: FloatArray = click): CollectingSink {
        val sink = CollectingSink()
        val frames = SongFilePipeline(sound) { engine }.run(songOf(song), sink)
        assertEquals("frames told", frames, sink.frames.toLong())
        return sink
    }

    private fun assertSeconds(seconds: Double, frames: Int) = assertEquals(seconds, frames.toDouble() / RATE_HZ, 2.0 / RATE_HZ)

    private fun loudestAt(sink: CollectingSink, fromSeconds: Double, toSeconds: Double): Float {
        val samples = sink.samples
        return ((fromSeconds * RATE_HZ).toInt() * 2 until (toSeconds * RATE_HZ).toInt() * 2).maxOf { abs(samples[it]) }
    }

    @Test
    fun `echoes 1 s apart are all there`() {
        val saved = save(soundOf(EffectTargets(delay = 1f), bpm = 60.0))
        for (echo in 1..6) assertEquals("echo $echo", 0.05f / (1 shl (echo - 1)), loudestAt(saved, echo + 0.01, echo + 0.09), 1e-6f)
        assertSeconds(6.1 + 1.1 + 0.2, saved.frames)
        assertEquals(0f, saved.samples.last(), 0f)
    }

    @Test
    fun `reverb rings out, and the file's end is silent`() {
        val saved = save(soundOf(EffectTargets(reverb = 1f), bpm = 300.0))
        assertSeconds(6 * 0.2 + 0.1 + 0.5 + 0.2, saved.frames)
        assertTrue(loudestAt(saved, 1.21, 1.29) >= 0.001f)
        assertTrue(loudestAt(saved, 1.31, 2.0) < 0.001f)
    }

    @Test
    fun `nothing is added without reverb and delay`() =
        assertEquals(clickFrames, save(soundOf(EffectTargets(vocals = 1f, lofi = 1f), bpm = 60.0)).frames)

    @Test
    fun `lo-fi's hiss does not keep the file going`() {
        val saved = save(soundOf(EffectTargets(reverb = 1f, lofi = 1f), bpm = 300.0))
        assertSeconds(0.1 + 1.2 + 0.2, saved.frames)
        assertEquals(0f, saved.samples.last(), 0f)
    }

    @Test
    fun `echoes that go on and on stop after 10 s`() {
        val loud = FloatArray(click.size) { 0.9f }
        assertEquals(clickFrames + 10 * RATE_HZ, save(soundOf(EffectTargets(delay = 1f), bpm = 60.0), loud).frames)
    }

    @Test
    fun `cancelled in the song or in its tail, nothing more is written and the effects are freed`() {
        val song = stereoSong(2.0)
        for (atFrame in listOf(0, RATE_HZ, song.size / 2 + RATE_HZ / 2)) {
            val made = EchoEngine()
            val sink = CollectingSink()
            var framesWhenCancelled = -1
            val pipeline = SongFilePipeline(soundOf(EffectTargets(delay = 1f), bpm = 60.0)) { made }
            assertThrows(CancellationException::class.java) {
                pipeline.run(songOf(song), sink) {
                    val framesNow = if (sink.channels == 0) 0 else sink.frames
                    if (framesNow >= atFrame && framesWhenCancelled < 0) framesWhenCancelled = framesNow
                    framesWhenCancelled >= 0
                }
            }
            assertTrue("$framesWhenCancelled frames, wanted $atFrame", framesWhenCancelled in atFrame..atFrame + 2 * SongFilePipeline.FRAMES_PER_BLOCK)
            if (atFrame > 0) assertEquals("written after the cancel", framesWhenCancelled, sink.frames)
            assertTrue(made.released.await(10, TimeUnit.SECONDS))
        }
    }

    @Test
    fun `a decoder that wraps the cancel and tries again does not hide it`() {
        val sink = CollectingSink()
        val pieces = songOf(stereoSong(1.0))
        val source = SongSoundSource { onPiece ->
            try {
                pieces.read(onPiece)
            } catch (_: CancellationException) {
                // Like Android's decoder: once more from the start, then its own error.
                try {
                    pieces.read(onPiece)
                } catch (e: CancellationException) {
                    throw IllegalStateException("Could not decode the song", e)
                }
            }
        }
        var asked = 0
        assertThrows(CancellationException::class.java) {
            SongFilePipeline(soundOf(EffectTargets.OFF, bpm = 60.0)) { engine }.run(source, sink) { ++asked == 3 }
        }
        assertEquals("asked again after the cancel", 3, asked)
    }
}
