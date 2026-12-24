package dev.musicplayer.music_player.songfile

import kotlin.math.abs
import kotlin.math.sqrt
import kotlin.random.Random

/**
 * Finds how many frames of silence an encoder puts in front: [testSound] goes through the encoder and a decoder, and
 * [framesInFront] looks where its noise is then. Noise is like itself at one place only, so the answer is exact.
 */
internal object EncoderSilence {
    const val TEST_FRAMES = 12_288
    private const val NOISE_START = 4_096
    private const val NOISE_FRAMES = 4_096
    private const val MOST_SILENCE_FRAMES = 4_096
    private const val NOISE_PEAK = 0.25f

    /** Two encoders gave over 0.9 at the right place and under 0.2 at all others. */
    private const val LEAST_LIKENESS = 0.6

    private val noise = Random(1).let { random -> FloatArray(NOISE_FRAMES) { (random.nextFloat() * 2 - 1) * NOISE_PEAK } }

    /** Silence, noise that is the same in all channels, silence. Interleaved. */
    fun testSound(channels: Int) = FloatArray(TEST_FRAMES * channels).also { sound ->
        for (i in noise.indices) for (channel in 0 until channels) sound[(NOISE_START + i) * channels + channel] = noise[i]
    }

    /** Null when the noise is not found in [decoded] (interleaved). */
    fun framesInFront(decoded: ShortArray, channels: Int): Int? {
        val first = FloatArray(decoded.size / channels) { decoded[it * channels].toFloat() }
        val latest = minOf(MOST_SILENCE_FRAMES, first.size - NOISE_START - NOISE_FRAMES)
        val best = (0..latest).maxByOrNull { likeness(first, NOISE_START + it) } ?: return null
        return best.takeIf { likeness(first, NOISE_START + best) >= LEAST_LIKENESS }
    }

    private fun likeness(sound: FloatArray, at: Int): Double {
        var product = 0.0
        var soundPower = 0.0
        var noisePower = 0.0
        for (i in noise.indices) {
            val sample = sound[at + i]
            product += sample * noise[i]
            soundPower += sample * sample
            noisePower += noise[i] * noise[i]
        }
        return if (soundPower == 0.0) 0.0 else abs(product) / sqrt(soundPower * noisePower)
    }
}
