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
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors
import kotlin.random.Random

/**
 * Speed changes while a song plays, through Media3's real pipeline, driven the way DefaultAudioSink
 * (1.11.1) drives it: a new speed first drains the pipeline to its end (with the decoder's
 * buffer still half taken), then flushes it. processBuffers loops `while (!pipeline.isEnded())`
 * without a bound, so a step that never ends there spins the playback thread forever.
 */
@OptIn(UnstableApi::class)
class SpeedChangeDrainTest {
    private val rate = 44_100
    private val channels = 2
    private val worker = Executors.newSingleThreadScheduledExecutor()

    @After
    fun stopWorker() {
        worker.shutdownNow()
    }

    private class Hang(message: String) : AssertionError(message)

    /** A made-up effect that halves the sound while on. */
    private class HalvingEngine : EffectsEngine {
        @Volatile var isOn = true
        override fun start(sampleRateHz: Int, isFresh: Boolean) = Unit
        override fun setTargets(targets: EffectTargets) = Unit
        override fun process(sound: ByteBuffer, frames: Int, channels: Int): Boolean {
            for (i in 0 until frames * channels) sound.putFloat(i * 4, sound.getFloat(i * 4) / 2)
            return isOn
        }
        override fun prepare(sampleRateHz: Int, targets: EffectTargets) = true
        override fun release() = Unit
    }

    /** DefaultAudioSink's handleBuffer, drainToEndOfStream and processBuffers, cut down to PCM. */
    private inner class Sink(
        private val random: Random,
        withEffects: Boolean,
        private var skipsSilence: Boolean,
        private val encoding: Int,
    ) {
        val silence = FloatSilenceSkippingAudioProcessor()
        val sonic = SonicAudioProcessor()
        val sound = SoundAudioProcessor(
            SoundChainSpec.UNCHANGED,
            effects = if (withEffects) EffectsStep(worker, EffectTargets(reverb = 0.5f)) { HalvingEngine() } else null,
        )
        private val trimming = TrimmingAudioProcessor().apply { setTrimFrameCount(1105, 0) }
        val pipeline = AudioProcessingPipeline(ImmutableList.of(trimming, silence, sonic, sound))
        private var inputBuffer: ByteBuffer? = null
        private var outputBuffer: ByteBuffer? = null
        private var afterDrainSpeed: Float? = null
        private var speed = 1f
        private var hasPendingConfiguration = false
        private var trackSpaceBytes = 0
        var writtenBytes = 0L

        init {
            silence.setEnabled(skipsSilence)
            pipeline.configure(AudioFormat(rate, channels, encoding))
            pipeline.flush(AudioProcessor.StreamMetadata.DEFAULT)
        }

        fun newRenderTick() {
            trackSpaceBytes = random.nextInt(0, 16_384)
        }

        /** Like EdgeSilence near a song's start and end: a change of silence skipping also drains first. */
        fun toggleSilenceSkipping() {
            skipsSilence = !skipsSilence
            afterDrainSpeed = speed
        }

        fun setSpeed(speed: Float) {
            this.speed = speed
            afterDrainSpeed = speed
        }

        /** The next song's format arrives (gapless): the same pipeline is configured while it still plays. */
        fun configureNextSong(rateHz: Int, trimStart: Int, trimEnd: Int) {
            trimming.setTrimFrameCount(trimStart, trimEnd)
            pipeline.configure(AudioFormat(rateHz, channels, encoding))
            hasPendingConfiguration = true
        }

        private fun applySpeedAndFlush() {
            sonic.setSpeed(speed)
            sound.setSpeed(speed)
            silence.setEnabled(skipsSilence)
            pipeline.flush(AudioProcessor.StreamMetadata.DEFAULT)
        }

        fun handleBuffer(buffer: ByteBuffer): Boolean {
            check(inputBuffer == null || buffer === inputBuffer)
            if (hasPendingConfiguration) {
                if (!drainToEndOfStream()) return false
                hasPendingConfiguration = false
                applySpeedAndFlush()
            }
            if (afterDrainSpeed != null) {
                if (!drainToEndOfStream()) return false
                applySpeedAndFlush()
                afterDrainSpeed = null
            }
            if (inputBuffer == null) {
                if (!buffer.hasRemaining()) return true
                inputBuffer = buffer
            }
            processBuffers()
            if (!inputBuffer!!.hasRemaining()) {
                inputBuffer = null
                return true
            }
            return false
        }

        fun drainToEndOfStream(): Boolean {
            pipeline.queueEndOfStream()
            processBuffers()
            return pipeline.isEnded && outputBuffer == null
        }

        private fun processBuffers() {
            drainOutputBuffer()
            if (outputBuffer != null) return
            var passes = 0
            while (!pipeline.isEnded) {
                if (++passes > MAX_PASSES) throw Hang("processBuffers never left its loop (the playback thread spins)")
                var toWrite: ByteBuffer
                while (pipeline.output.also { toWrite = it }.hasRemaining()) {
                    if (toWrite.hasRemaining()) outputBuffer = toWrite
                    drainOutputBuffer()
                    if (outputBuffer != null) return
                }
                val input = inputBuffer
                if (input == null || !input.hasRemaining()) return
                pipeline.queueInput(input)
            }
        }

        private fun drainOutputBuffer() {
            val output = outputBuffer ?: return
            val bytes = minOf(output.remaining(), trackSpaceBytes)
            output.position(output.position() + bytes)
            trackSpaceBytes -= bytes
            writtenBytes += bytes
            if (!output.hasRemaining()) outputBuffer = null
        }
    }

    private var isQuiet = false

    private fun decodedBlock(frames: Int, encoding: Int, random: Random? = null): ByteBuffer {
        if (random != null && random.nextInt(20) == 0) isQuiet = !isQuiet
        val isFloat = encoding == C.ENCODING_PCM_FLOAT
        val block = ByteBuffer.allocateDirect(frames * channels * if (isFloat) 4 else 2).order(ByteOrder.nativeOrder())
        repeat(frames * channels) {
            if (isFloat) block.putFloat(if (isQuiet) 0f else 8000 / 32768f) else block.putShort(if (isQuiet) 0 else 8000)
        }
        block.flip()
        return block
    }

    /** Plays songs back to back while the speed slider is dragged; fails on a hang or a drain that never ends. */
    private fun playWhileDraggingSpeed(
        seed: Int,
        withEffects: Boolean,
        skipsSilence: Boolean = false,
        encoding: Int = C.ENCODING_PCM_16BIT,
        songs: Int = 4,
        seconds: Int = 6,
    ) {
        val random = Random(seed)
        val sink = Sink(random, withEffects, skipsSilence, encoding)
        var ticksWithoutProgress = 0
        repeat(songs) { song ->
            val songRate = if (random.nextBoolean()) 44_100 else 48_000
            if (song > 0) sink.configureNextSong(songRate, random.nextInt(0, 2_500), random.nextInt(0, 1_500))
            var framesLeft = seconds * songRate
            var block = decodedBlock(1152, encoding)
            while (framesLeft > 0) {
                sink.newRenderTick()
                if (random.nextInt(6) == 0) sink.setSpeed(SPEEDS[random.nextInt(SPEEDS.size)])
                if (skipsSilence && random.nextInt(40) == 0) sink.toggleSilenceSkipping()
                val before = sink.writtenBytes
                var accepted = 0
                while (accepted < 4 && framesLeft > 0 && sink.handleBuffer(block)) {
                    accepted++
                    framesLeft -= 1152
                    block = decodedBlock(1152, encoding, random)
                }
                ticksWithoutProgress = if (accepted == 0 && sink.writtenBytes == before) ticksWithoutProgress + 1 else 0
                if (ticksWithoutProgress > MAX_STILL_TICKS) throw Hang("no sound went out for $MAX_STILL_TICKS render calls (seed $seed, song $song)")
            }
        }
        var rounds = 0
        while (!sink.drainToEndOfStream()) {
            sink.newRenderTick()
            if (++rounds > MAX_STILL_TICKS) throw Hang("the last song never ended (seed $seed)")
        }
        assertTrue(sink.pipeline.isEnded)
    }

    @Test
    fun `dragging the speed slider never hangs the playback, without effects`() {
        repeat(SEEDS) { playWhileDraggingSpeed(it, withEffects = false) }
    }

    @Test
    fun `dragging the speed slider never hangs the playback, with effects`() {
        repeat(SEEDS) { playWhileDraggingSpeed(it, withEffects = true) }
    }

    @Test
    fun `dragging the speed slider never hangs the playback, with silence skipping`() {
        repeat(SEEDS) { playWhileDraggingSpeed(it, withEffects = false, skipsSilence = true) }
    }

    @Test
    fun `dragging the speed slider never hangs the playback, with silence skipping and effects`() {
        repeat(SEEDS) { playWhileDraggingSpeed(it, withEffects = true, skipsSilence = true) }
    }

    @Test
    fun `dragging the speed slider never hangs the playback, float sound (hi-res songs)`() {
        repeat(SEEDS) { playWhileDraggingSpeed(it, withEffects = false, encoding = C.ENCODING_PCM_FLOAT) }
    }

    @Test
    fun `dragging the speed slider never hangs the playback, float sound with silence skipping and effects`() {
        repeat(SEEDS) { playWhileDraggingSpeed(it, withEffects = true, skipsSilence = true, encoding = C.ENCODING_PCM_FLOAT) }
    }

    private companion object {
        val SPEEDS = floatArrayOf(0.85f, 0.9f, 0.95f, 1f, 1.05f, 1.1f, 1.25f, 1.35f, 1.5f)
        const val SEEDS = 200
        const val MAX_PASSES = 100_000
        const val MAX_STILL_TICKS = 2_000
    }
}
