package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessingPipeline
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.TrimmingAudioProcessor
import com.google.common.collect.ImmutableList
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * The end of a song through Media3's real [AudioProcessingPipeline], the way DefaultAudioSink
 * drains it before the next song. With another active step before the sound step (trimming of an
 * AAC or MP3 file's encoder delay, or Sonic at a speed other than 1×), the pipeline calls the sound
 * step's queueEndOfStream again on every pass. The sound step must still end, and send its last
 * frames once.
 */
@OptIn(UnstableApi::class)
class SoundProcessorEndOfStreamTest {
    private val rate = 44_100
    private val channels = 2
    private val flat = DefaultOutputSounds.flat.copy(isPreampAuto = false, preampDb = 0.0)

    @Test
    fun `a song with encoder delay and padding ends, with every frame out once`() {
        val trimming = TrimmingAudioProcessor().apply { setTrimFrameCount(TRIM_START_FRAMES, TRIM_END_FRAMES) }
        val result = drainSong(trimming, inputFrames = rate)
        assertTrue("the pipeline never ended (endless silence after the song)", result.isEnded)
        // Trimming drops the end padding only when the next song is already configured; here
        // the stream just ends, so the padding is sent too.
        assertEquals(rate - TRIM_START_FRAMES, result.outputFrames)
    }

    @Test
    fun `a song played at 1,5x ends`() {
        val sonic = SonicAudioProcessor().apply { setSpeed(1.5f) }
        val result = drainSong(sonic, inputFrames = rate)
        assertTrue("the pipeline never ended (endless silence after the song)", result.isEnded)
        assertEquals(rate / 1.5, result.outputFrames.toDouble(), 64.0)
    }

    @Test
    fun `the sound step alone ends with every frame out once`() {
        val result = drainSong(before = null, inputFrames = rate)
        assertTrue(result.isEnded)
        assertEquals(rate, result.outputFrames)
    }

    private class DrainResult(val isEnded: Boolean, val outputFrames: Int)

    /** Feeds a 16-bit song in decoder-sized blocks, ends it and drains like DefaultAudioSink. */
    private fun drainSong(before: AudioProcessor?, inputFrames: Int): DrainResult {
        val sound = SoundAudioProcessor(SoundChainSpec.of(flat))
        val steps = listOfNotNull(before, sound)
        val pipeline = AudioProcessingPipeline(ImmutableList.copyOf(steps))
        pipeline.configure(AudioFormat(rate, channels, C.ENCODING_PCM_16BIT))
        pipeline.flush(AudioProcessor.StreamMetadata.DEFAULT)

        var outputBytes = 0
        var outputReads = 0
        // Bounded: the bug this guards against is a pipeline that sends silence forever.
        fun takeOutput() {
            while (outputReads < MAX_OUTPUT_READS) {
                outputReads++
                val output = pipeline.output
                if (!output.hasRemaining()) return
                outputBytes += output.remaining()
                output.position(output.limit())
            }
        }

        var framesLeft = inputFrames
        while (framesLeft > 0) {
            val frames = minOf(BLOCK_FRAMES, framesLeft)
            val block = ByteBuffer.allocateDirect(frames * channels * 2).order(ByteOrder.nativeOrder())
            repeat(frames * channels) { block.putShort(1000) }
            block.flip()
            while (block.hasRemaining()) {
                pipeline.queueInput(block)
                takeOutput()
            }
            framesLeft -= frames
        }
        pipeline.queueEndOfStream()
        var rounds = 0
        while (!pipeline.isEnded && rounds < MAX_DRAIN_ROUNDS) {
            takeOutput()
            rounds++
        }
        return DrainResult(pipeline.isEnded, outputBytes / (channels * Float.SIZE_BYTES))
    }

    private companion object {
        const val BLOCK_FRAMES = 1024
        const val TRIM_START_FRAMES = 2112
        const val TRIM_END_FRAMES = 500
        const val MAX_DRAIN_ROUNDS = 1000
        const val MAX_OUTPUT_READS = 100_000
    }
}
