package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioSink
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Test
import java.lang.reflect.Proxy
import java.nio.ByteBuffer
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** 8D switched on during a one-channel song: the sink is configured once more, with the same settings. */
@OptIn(UnstableApi::class)
class StereoSwitchingAudioSinkTest {
    private val worker = Executors.newSingleThreadScheduledExecutor()

    @After
    fun stopWorker() {
        worker.shutdownNow()
    }

    private class NoEngine : EffectsEngine {
        override fun start(sampleRateHz: Int, isFresh: Boolean) = Unit
        override fun setTargets(targets: EffectTargets) = Unit
        override fun process(sound: ByteBuffer, frames: Int, channels: Int) = true
        override fun prepare(sampleRateHz: Int, targets: EffectTargets) = true
        override fun release() = Unit
    }

    /** An AudioSink that only counts its configure calls and takes every buffer. */
    private fun countingSink(configured: MutableList<AudioSink.AudioSinkConfig>): AudioSink =
        Proxy.newProxyInstance(AudioSink::class.java.classLoader, arrayOf(AudioSink::class.java)) { _, method, args ->
            if (method.name == "configure") configured.add(args[0] as AudioSink.AudioSinkConfig)
            when (method.returnType) {
                java.lang.Boolean.TYPE -> true
                Integer.TYPE -> 0
                java.lang.Long.TYPE -> 0L
                java.lang.Float.TYPE -> 0f
                else -> null
            }
        } as AudioSink

    @Test
    fun `8D switched on during a one-channel song configures the sink again once`() {
        val processor = SoundAudioProcessor(SoundChainSpec.UNCHANGED, effects = EffectsStep(worker) { NoEngine() })
        val harness = ProcessorHarness(processor, channelCount = 1)
        harness.feed(ProcessorHarness.sine(440.0, 0.5, 0.05, channelCount = 1))
        val configured = ArrayList<AudioSink.AudioSinkConfig>()
        val sink = StereoSwitchingAudioSink(countingSink(configured), processor)
        val format = Format.Builder().setSampleMimeType(MimeTypes.AUDIO_RAW).setChannelCount(1).setSampleRate(44_100).build()
        val config = AudioSink.AudioSinkConfig.Builder(format).build()
        sink.configure(config)
        val buffer = ByteBuffer.allocateDirect(0)

        sink.handleBuffer(buffer, 0, 1)
        assertEquals("8D off: nothing to do", 1, configured.size)

        processor.setEffects(EffectTargets(eightD = 1f))
        worker.submit {}.get(5, TimeUnit.SECONDS)
        sink.handleBuffer(buffer, 0, 1)
        sink.handleBuffer(buffer, 0, 1)
        assertEquals(listOf(config, config), configured)
    }
}
