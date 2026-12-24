package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.sound.EffectTargets
import dev.musicplayer.music_player.sound.EffectsEngine
import java.nio.ByteBuffer
import java.util.concurrent.CountDownLatch
import kotlin.math.tanh

/**
 * Made-up effects that, like the real ones, remember the sound before and follow every setting that
 * reaches them: reverb and delay echo once a beat, vocals bends the sound (so the order of the steps
 * and the level count), lo-fi adds a hiss that never stops.
 */
class EchoEngine : EffectsEngine {
    val targets = ArrayList<EffectTargets>()
    val released = CountDownLatch(1)
    private var rateHz = 0
    private var line = FloatArray(0)
    private var at = 0

    override fun start(sampleRateHz: Int, isFresh: Boolean) {
        check(targets.isNotEmpty()) { "The settings must come before the start" }
        if (sampleRateHz == rateHz) return
        rateHz = sampleRateHz
        line = FloatArray((targets.last().beatSeconds * sampleRateHz).toInt() * 2)
    }

    override fun setTargets(targets: EffectTargets) {
        this.targets.add(targets)
    }

    override fun process(sound: ByteBuffer, frames: Int, channels: Int): Boolean {
        val now = targets.last()
        if (!now.isAnyOn) return false
        for (i in 0 until frames * channels) {
            var sample = sound.getFloat(i * Float.SIZE_BYTES)
            if (now.vocals > 0) sample = tanh(sample * 2 * now.level)
            if (now.lofi > 0) sample += if (i % 4 < 2) HISS else -HISS
            val echo = line[at]
            line[at] = sample + echo * FEEDBACK
            at = (at + 1) % line.size
            sound.putFloat(i * Float.SIZE_BYTES, sample * (1 - now.width / 4) + echo * maxOf(now.reverb, now.delay))
        }
        return true
    }

    override fun prepare(sampleRateHz: Int, targets: EffectTargets) = true

    override fun release() = released.countDown()

    companion object {
        const val FEEDBACK = 0.5f
        const val HISS = 0.01f
    }
}
