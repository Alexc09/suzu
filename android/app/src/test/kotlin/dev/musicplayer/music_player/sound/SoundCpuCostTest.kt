package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqFilter
import dev.musicplayer.music_player.bridge.EqFilterType
import dev.musicplayer.music_player.bridge.EqPoint
import dev.musicplayer.music_player.bridge.OutputSound
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.random.Random

/**
 * How long the heaviest likely chain takes on this computer's JVM: 10 points, 10 AutoEq filters,
 * both shelves, levelling and the limiter, over 60 s of 44.1 kHz stereo. A phone is several times
 * slower, so this only shows the order of magnitude.
 */
class SoundCpuCostTest {
    @Test
    fun `the full chain runs far faster than real time`() {
        val sound = DefaultOutputSounds.flat.copy(
            bassDb = 4.0,
            trebleDb = -2.0,
            points = List(10) { EqPoint(60.0 * (it + 1) * (it + 1), if (it % 2 == 0) 3.0 else -2.0, 1.2) },
            autoEqFilters = List(10) { EqFilter(EqFilterType.PEAK, 100.0 * (it + 1) * 1.7, -1.5, 2.0) },
            isLevellingOn = true,
        )
        val withoutSoftening = costOf("full chain", sound)
        val withSoftening = costOf("full chain, loud parts softened", sound.copy(isSofteningOn = true))
        val flat = DefaultOutputSounds.flat
        costOf("levelling and limiter", flat)
        costOf("levelling and limiter, loud parts softened", flat.copy(isSofteningOn = true))
        assertTrue(withoutSoftening < 1 && withSoftening < 1)
    }

    /** Seconds of work per second of sound. */
    private fun costOf(name: String, sound: OutputSound): Double {
        val seconds = 60
        val random = Random(5)
        val block = FloatArray(4096 * 2) { (random.nextDouble() * 1.6 - 0.8).toFloat() }
        val warmUp = ProcessorHarness(SoundAudioProcessor(SoundChainSpec.of(sound)), keepsOutput = false)
        repeat(20) { warmUp.feed(block, framesPerBlock = 4096) }

        val harness = ProcessorHarness(SoundAudioProcessor(SoundChainSpec.of(sound)), keepsOutput = false)
        val blocks = seconds * 44_100 / 4096
        val started = System.nanoTime()
        repeat(blocks) { harness.feed(block, framesPerBlock = 4096) }
        val elapsedSeconds = (System.nanoTime() - started) / 1e9
        val audioSeconds = blocks * 4096 / 44_100.0
        println("SOUND_CPU_COST %s: %.2f ms per second of audio".format(name, elapsedSeconds / audioSeconds * 1000))
        return elapsedSeconds / audioSeconds
    }
}
