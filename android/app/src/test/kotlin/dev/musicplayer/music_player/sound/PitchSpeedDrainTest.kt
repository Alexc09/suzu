package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.audio.AudioProcessingPipeline
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.TrimmingAudioProcessor
import com.google.common.collect.ImmutableList
import org.junit.Assert.assertEquals
import org.junit.Assert.fail
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.PI
import kotlin.math.sin

/**
 * A speed drag while the pitch is not 0, through the app's own chain ([SoundAudioProcessorChain])
 * behind Media3's trimming step, the way DefaultAudioSink 1.11.1 applies each new speed: drain the
 * pipeline to its end, then apply the speed and flush.
 *
 * Media3's AudioProcessingPipeline calls queueEndOfStream() on Sonic again on every pass while the
 * step before it has ended. At a pitch below 1, each repeated call gives Sonic about one more frame
 * of output, so the drain never ends and the playback thread spins (androidx/media#3623).
 */
@OptIn(UnstableApi::class)
class PitchSpeedDrainTest {
    private val channels = 2

    private fun toneBlock(rateHz: Int, startFrame: Int, frames: Int, encoding: Int): ByteBuffer {
        val isFloat = encoding == C.ENCODING_PCM_FLOAT
        val block = ByteBuffer.allocateDirect(frames * channels * if (isFloat) 4 else 2).order(ByteOrder.nativeOrder())
        for (frame in startFrame until startFrame + frames) {
            val sample = 8000 * sin(2 * PI * 220.0 * frame / rateHz)
            repeat(channels) { if (isFloat) block.putFloat((sample / 32768).toFloat()) else block.putShort(sample.toInt().toShort()) }
        }
        block.flip()
        return block
    }

    private fun takeAllOutput(pipeline: AudioProcessingPipeline) {
        var output: ByteBuffer
        while (pipeline.output.also { output = it }.hasRemaining()) output.position(output.limit())
    }

    /**
     * Drags the speed 1.0 → 1.5 in 0.05 steps at [pitch], draining before each new speed, in 12
     * rounds that play 1 to 12 blocks of a tone between two speeds (whether a drain spins depends
     * on the sound left in Sonic).
     */
    private fun dragSpeed(rateHz: Int, pitch: Float, encoding: Int = C.ENCODING_PCM_16BIT) {
        for (blocksPerStep in 1..12) dragSpeedOnce(rateHz, pitch, blocksPerStep, encoding)
    }

    private fun dragSpeedOnce(rateHz: Int, pitch: Float, blocksPerStep: Int, encoding: Int) {
        val sound = SoundAudioProcessor(SoundChainSpec.UNCHANGED, effects = null)
        val chain = SoundAudioProcessorChain(sound)
        val trimming = TrimmingAudioProcessor().apply { setTrimFrameCount(1105, 0) }
        val pipeline = AudioProcessingPipeline(ImmutableList.builder<AudioProcessor>().add(trimming).add(*chain.audioProcessors).build())
        pipeline.configure(AudioFormat(rateHz, channels, encoding))
        chain.applyPlaybackParameters(PlaybackParameters(1f, pitch))
        pipeline.flush(AudioProcessor.StreamMetadata.DEFAULT)
        var frame = 0
        var speed = 1f
        for (step in 1..10) {
            repeat(blocksPerStep) {
                val block = toneBlock(rateHz, frame, 1152, encoding)
                frame += 1152
                while (block.hasRemaining()) {
                    pipeline.queueInput(block)
                    takeAllOutput(pipeline)
                }
            }
            // A new speed: DefaultAudioSink.drainToEndOfStream, whose processBuffers loops
            // `while (!pipeline.isEnded())` with no bound. A pass limit stands in for a spin.
            pipeline.queueEndOfStream()
            var passes = 0
            while (!pipeline.isEnded) {
                if (++passes > MAX_PASSES) {
                    fail("The drain before speed ${1f + step * 0.05f} never ended at $rateHz Hz, pitch $pitch, speed $speed, $blocksPerStep blocks a step")
                }
                takeAllOutput(pipeline)
            }
            speed = 1f + step * 0.05f
            chain.applyPlaybackParameters(PlaybackParameters(speed, pitch))
            pipeline.flush(AudioProcessor.StreamMetadata.DEFAULT)
        }
        // The sound step (the BPM-synced Delay) gets the last speed of the drag.
        assertEquals(speed, sound.speedInSoundStep, 0.0001f)
    }

    @Test(timeout = 20_000)
    fun `a speed drag at -3 semitones drains every time, 44100 Hz`() = dragSpeed(44_100, MINUS_THREE_SEMITONES)

    @Test(timeout = 20_000)
    fun `a speed drag at -3 semitones drains every time, 48000 Hz`() = dragSpeed(48_000, MINUS_THREE_SEMITONES)

    @Test(timeout = 20_000)
    fun `a speed drag at +3 semitones drains every time`() {
        dragSpeed(44_100, PLUS_THREE_SEMITONES)
        dragSpeed(48_000, PLUS_THREE_SEMITONES)
    }

    @Test(timeout = 20_000)
    fun `a speed drag at -3 and +3 semitones drains every time, float sound (hi-res songs)`() {
        dragSpeed(96_000, MINUS_THREE_SEMITONES, C.ENCODING_PCM_FLOAT)
        dragSpeed(44_100, MINUS_THREE_SEMITONES, C.ENCODING_PCM_FLOAT)
        dragSpeed(96_000, PLUS_THREE_SEMITONES, C.ENCODING_PCM_FLOAT)
    }

    private companion object {
        const val MINUS_THREE_SEMITONES = 0.8408964f
        const val PLUS_THREE_SEMITONES = 1.1892071f
        const val MAX_PASSES = 100_000
    }
}
