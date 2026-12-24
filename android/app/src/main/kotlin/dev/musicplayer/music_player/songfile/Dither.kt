package dev.musicplayer.music_player.songfile

import kotlin.math.floor

/** How exactly a file without loss holds its samples. */
enum class SampleBits(val count: Int) {
    SIXTEEN(16),
    TWENTY_FOUR(24);

    val bytes: Int get() = count / Byte.SIZE_BITS

    /** One more than the largest sample: full scale. */
    val fullScale: Int get() = 1 shl (count - 1)

    companion object {
        /** For a song whose samples really have [realBits] bits (a 24-bit file that was decoded to 16 has 16). */
        fun forSong(realBits: Int): SampleBits = if (realBits > SIXTEEN.count) TWENTY_FOUR else SIXTEEN
    }
}

/**
 * Rounds a song's float samples to whole numbers of [bits]. Before rounding it adds TPDF dither (two random numbers
 * of up to half a step each): the rounding is then heard as a faint even hiss and not as distortion of soft sounds.
 *
 * - A sample of exactly 0 gets no dither, so digital silence stays digital silence. Its rounding has no error to hide.
 * - The random numbers always start at the same place, and each sample takes one step, so the same sound gives the
 *   same file, however it is cut into pieces.
 * - Samples above full scale are cut to it, and "not a number" becomes 0.
 *
 * One [Dither] per file.
 */
class Dither(bits: SampleBits) {
    private val fullScale = bits.fullScale.toDouble()
    private var state = SEED

    /** Rounds [count] samples of [samples] from [from] on into the start of [out]. */
    fun round(samples: FloatArray, from: Int, count: Int, out: IntArray) {
        for (i in 0 until count) out[i] = round(samples[from + i])
    }

    private fun round(sample: Float): Int {
        val random = nextRandom()
        if (sample == 0f || sample.isNaN()) return 0
        val dither = (random.toInt().toDouble() + (random ushr Int.SIZE_BITS).toInt()) * HALF_STEP_PER_RANDOM
        return floor(sample * fullScale + dither + 0.5).coerceIn(-fullScale, fullScale - 1).toInt()
    }

    /** SplitMix64: 64 even bits, enough for two independent numbers. */
    private fun nextRandom(): Long {
        state += -0x61c8864680b583ebL
        var mixed = state
        mixed = (mixed xor (mixed ushr 30)) * -0x40a7b892e31b1a47L
        mixed = (mixed xor (mixed ushr 27)) * -0x6b2fb644ecceee15L
        return mixed xor (mixed ushr 31)
    }

    private companion object {
        const val SEED = 0L

        /** Makes a random Int (-2^31 to 2^31) a number from -0.5 to 0.5. */
        const val HALF_STEP_PER_RANDOM = 1.0 / (1L shl 32)
    }
}
