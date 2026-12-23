package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.analysis.R128Loudness
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.log10
import kotlin.math.pow
import kotlin.math.sin
import kotlin.random.Random

/** Made-up music for the tests of [LoudPartSoftener], and what they measure. 44.1 kHz stereo, interleaved. */
object SofteningSounds {
    const val RATE = 44_100
    private const val BEAT_SECONDS = 0.5

    /** A chord with a noisy hit on every beat (120 BPM); [levelDb] says how loud it is at each second. */
    fun music(seconds: Double, seed: Int = 1, levelDb: (Double) -> Double): FloatArray {
        val random = Random(seed)
        val frames = (seconds * RATE).toInt()
        val sound = FloatArray(frames * 2)
        for (frame in 0 until frames) {
            val t = frame.toDouble() / RATE
            val level = 10.0.pow(levelDb(t) / 20)
            val chord = CHORD_HZ.sumOf { sin(2 * PI * it * t) } / CHORD_HZ.size
            val hit = exp(-(t % BEAT_SECONDS) / 0.06)
            for (side in 0..1) sound[frame * 2 + side] = (level * (0.16 * chord + 0.3 * hit * (random.nextDouble() * 2 - 1))).toFloat()
        }
        return sound
    }

    /** One drum hit every 4 s, [hitDb] over a quiet chord. */
    fun drumHits(seconds: Double, seed: Int = 1): FloatArray {
        val random = Random(seed)
        val sound = music(seconds, seed) { -16.0 }
        for (frame in 0 until sound.size / 2) {
            val sinceHit = (frame.toDouble() / RATE) % HIT_EVERY_SECONDS - HIT_AFTER_SECONDS
            if (sinceHit < 0) continue
            val hit = 0.9 * exp(-sinceHit / 0.05) * (0.6 * sin(2 * PI * 90 * sinceHit) + 0.4 * (random.nextDouble() * 2 - 1))
            for (side in 0..1) sound[frame * 2 + side] += hit.toFloat()
        }
        return sound
    }

    const val HIT_EVERY_SECONDS = 4.0
    const val HIT_AFTER_SECONDS = 2.0

    fun lufs(sound: FloatArray, fromSecond: Double = 0.0, toSecond: Double = sound.size / 2.0 / RATE): Double {
        val from = (fromSecond * RATE).toInt() * 2
        val part = sound.copyOfRange(from, minOf(sound.size, (toSecond * RATE).toInt() * 2))
        return R128Loudness(RATE, 2).apply { push(part, part.size / 2) }.integratedLufs()!!
    }

    /** [sound] through the whole processor, as a song whose loudness is known. */
    fun play(sound: FloatArray, isSofteningOn: Boolean, rule: SofteningRule = SofteningRule(), loudnessLufs: Double = lufs(sound)): FloatArray {
        val song = StreamSong(1L, SongLoudness(loudnessLufs, LoudnessSource.MEASURED))
        val spec = SoundChainSpec.of(DefaultOutputSounds.flat.copy(isSofteningOn = isSofteningOn, targetLufs = TARGET_LUFS))
        val harness = ProcessorHarness(SoundAudioProcessor(spec, streamSongOf = { song }, softeningRule = rule))
        harness.feed(sound)
        return harness.finish()
    }

    /** Quiet, so the made-up peaks stay below full scale and the limiter does nothing. */
    const val TARGET_LUFS = -18.0

    /** How much softening turned the sound down, every 0.1 s, in dB (0 or below). */
    fun gainsDb(without: FloatArray, with: FloatArray): DoubleArray {
        val step = RATE / 10
        return DoubleArray(without.size / 2 / step) { index ->
            // The loudest sample of the first 5 ms: a gain can't be read from a sample near 0.
            val from = index * step * 2
            val at = (from until from + RATE / 200 * 2).maxBy { abs(without[it]) }
            20 * log10((with[at] / without[at]).toDouble())
        }
    }

    /** The largest gain change over any whole second, in dB. */
    fun largestChangePerSecond(gainsDb: DoubleArray): Double =
        (10 until gainsDb.size).maxOf { abs(gainsDb[it] - gainsDb[it - 10]) }

    private val CHORD_HZ = doubleArrayOf(110.0, 220.0, 277.2, 329.6, 440.0, 880.0)
}
