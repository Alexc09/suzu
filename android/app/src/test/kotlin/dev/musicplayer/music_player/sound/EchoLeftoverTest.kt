package dev.musicplayer.music_player.sound

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.math.abs

/** No old echo sounds into a later song. The made-up engine keeps and drops its echoes by the rules of effects_engine.cpp `Start`. */
class EchoLeftoverTest {
    private class Echo : EffectsEngine {
        private var rate = 0
        private var now = EffectTargets.OFF
        private var line = FloatArray(0)
        private var at = 0

        override fun start(sampleRateHz: Int, isFresh: Boolean) {
            if (sampleRateHz == rate && !isFresh) return
            rate = sampleRateHz
            line = FloatArray(rate) // half a second of two channels
            at = 0
        }

        override fun setTargets(targets: EffectTargets) { now = targets }

        override fun process(sound: ByteBuffer, frames: Int, channels: Int): Boolean {
            if (!now.isAnyOn) { line.fill(0f); return false } // faded out: the parts are given back
            for (i in 0 until frames * channels) {
                val dry = sound.getFloat(i * 4)
                val echo = line[at]
                line[at] = dry + echo * 0.5f
                at = (at + 1) % line.size
                sound.putFloat(i * 4, dry + echo * now.delay)
            }
            return true
        }

        override fun prepare(sampleRateHz: Int, targets: EffectTargets) = true
        override fun release() = Unit
    }

    private val worker = Executors.newSingleThreadScheduledExecutor()
    private val on = EffectTargets(delay = 1f)
    private val tone = ProcessorHarness.sine(440.0, 0.4, 1.0)
    private val silence = FloatArray(tone.size)
    private val processor = SoundAudioProcessor(SoundChainSpec.UNCHANGED, effects = EffectsStep(worker, on) { Echo() })

    @After fun stop() { worker.shutdownNow() }

    private fun set(targets: EffectTargets) {
        processor.setEffects(targets)
        worker.submit {}.get(5, TimeUnit.SECONDS)
    }

    private fun loudest(samples: FloatArray) = samples.maxOf { abs(it) }

    private fun play(samples: FloatArray, channels: Int = 2): Float =
        ProcessorHarness(processor, channelCount = channels).run { feed(samples); loudest(finish()) }

    @Test fun `control, the next song goes on under the echo`() {
        play(tone)
        assertTrue(play(silence) > 0.1f)
    }

    @Test fun `a jump drops the echo`() {
        play(tone)
        processor.onSoundDropped()
        assertEquals(0f, play(silence), 0f)
    }

    @Test fun `switched off while paused, then a jump, then on again`() {
        play(tone)
        set(EffectTargets.OFF)
        processor.onSoundDropped()
        set(on)
        assertEquals(0f, play(silence), 0f)
    }

    @Test fun `switched off, music goes on, switched on again`() {
        play(tone)
        set(EffectTargets.OFF)
        play(silence)
        set(on)
        assertEquals(0f, play(silence), 0f)
    }

    @Test fun `a six-channel song between two stereo songs, the first one's echo is long over`() {
        play(tone)
        play(FloatArray(44_100 * 6 * 5), channels = 6)
        assertEquals(0f, play(silence), 0f)
    }
}
