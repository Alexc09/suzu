package dev.musicplayer.music_player.sound

import android.util.Log
import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor.AudioFormat
import androidx.media3.common.util.UnstableApi
import dev.musicplayer.music_player.bridge.ReverbRoom
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.sin

/** The real effects inside [SoundAudioProcessor], on generated sound. Times go to logcat, tag EffectsTest. */
@androidx.annotation.OptIn(UnstableApi::class)
class EffectsOnDeviceTest {
    private val worker = Executors.newSingleThreadScheduledExecutor()

    @After
    fun stopWorker() {
        worker.shutdownNow()
    }

    private val all = EffectTargets(1f, 1f, 1f, 1f, 1f, 1f, 1f, ReverbRoom.HALL)
    private val each = mapOf(
        "off" to EffectTargets.OFF,
        "vocals" to EffectTargets(vocals = 1f),
        "width" to EffectTargets(width = 1f),
        "lo-fi" to EffectTargets(lofi = 1f),
        "chorus" to EffectTargets(chorus = 1f),
        "flanger" to EffectTargets(flanger = 1f),
        "delay" to EffectTargets(delay = 1f),
        "small room" to EffectTargets(reverb = 1f, room = ReverbRoom.SMALL_ROOM),
        "stage" to EffectTargets(reverb = 1f, room = ReverbRoom.STAGE),
        "hall" to EffectTargets(reverb = 1f, room = ReverbRoom.HALL),
        "all" to all,
    )

    private fun processor(targets: EffectTargets, rate: Int, channels: Int, effects: EffectsStep? = EffectsStep(worker, targets)) =
        SoundAudioProcessor(SoundChainSpec.UNCHANGED, effects = effects).apply {
            configure(AudioFormat(rate, channels, C.ENCODING_PCM_16BIT))
            flush()
        }

    private fun loudTone(rate: Int, channels: Int, seconds: Double) = ShortArray((rate * seconds).toInt() * channels) { i ->
        val t = (i / channels).toDouble() / rate
        (32_000 * sin(2 * PI * (110 + 110 * (i % channels)) * t)).toInt().toShort()
    }

    private fun SoundAudioProcessor.play(sound: ShortArray, channels: Int, framesPerBuffer: Int): FloatArray {
        val out = ArrayList<Float>(sound.size)
        for (start in sound.indices step framesPerBuffer * channels) {
            val end = minOf(sound.size, start + framesPerBuffer * channels)
            val buffer = ByteBuffer.allocateDirect((end - start) * 2).order(ByteOrder.nativeOrder())
            for (i in start until end) buffer.putShort(sound[i])
            buffer.flip()
            queueInput(buffer)
            val played = output
            while (played.hasRemaining()) out.add(played.float)
        }
        return out.toFloatArray()
    }

    @Test
    fun neverAboveFullScaleAtAnyRateAndChannelCount() {
        for (rate in listOf(44_100, 48_000, 96_000)) for (channels in listOf(1, 2, 6)) for ((name, targets) in each) {
            val sound = loudTone(rate, channels, 1.0)
            val played = processor(targets, rate, channels).play(sound, channels, 1021)
            assertTrue("$name at $rate Hz, $channels channels", played.all { it.isFinite() && abs(it) <= 1f })
            if (targets.isAnyOn && channels < 6) continue
            assertArrayEquals(processor(targets, rate, channels, effects = null).play(sound, channels, 1021), played, 0f)
        }
    }

    @Test
    fun workPerMinuteOfMusic() {
        val seconds = 60
        val rate = 44_100
        val frames = 4096
        val buffer = ByteBuffer.allocateDirect(frames * 4).order(ByteOrder.nativeOrder())
        loudTone(rate, 2, frames.toDouble() / rate + 0.001).take(frames * 2).forEach { buffer.putShort((it / 4).toShort()) }
        for (round in 1..2) for ((name, targets) in each) {
            val processor = processor(targets, rate, 2)
            val started = System.nanoTime()
            repeat(seconds * rate / frames) {
                buffer.rewind()
                processor.queueInput(buffer)
                processor.output
            }
            if (round == 2) Log.i("EffectsTest", "$name: ${(System.nanoTime() - started) / 1_000_000} ms per minute of music")
        }
    }
}
