package dev.musicplayer.music_player.analysis

import kotlin.math.PI
import kotlin.math.log10
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.tan

/**
 * Integrated loudness of one song (ITU-R BS.1770-4 / EBU R128), in LUFS. Feed the decoded song in
 * chunks of interleaved float samples with [push], then read [integratedLufs]; only one number per
 * 100 ms is kept, so the song is never held in memory.
 *
 * Written in Kotlin instead of building libebur128 through JNI: the decoder already gives float
 * PCM, the maths is small, and the build needs no native download. It follows libebur128 and
 * pyloudnorm: the K-weighting filters are derived from their analog prototypes for the song's own
 * sample rate (at 48 kHz they equal the BS.1770 table), 400 ms blocks every 100 ms, channel
 * weights 1.0 for left, right and centre and 1.41 for the surround channels, the LFE channel left
 * out, an absolute gate at −70 LUFS and a relative gate 10 LU below the mean of the blocks above it.
 *
 * Channel layout follows libebur128's default map (Android's decoder order is the same):
 * 4 channels = L R Ls Rs; 5 = L R C Ls Rs; 6 or more = L R C LFE Ls Rs, with any further channels
 * (side surrounds in 7.1) weighted as surround.
 */
class R128Loudness(sampleRate: Int, private val channels: Int) {
    private val weights = channelWeights(channels)
    private val filters = Array(channels) { KWeighting(sampleRate) }
    private val hopFrames = (sampleRate * HOP_SECONDS).roundToInt().coerceAtLeast(1)

    /** Weighted sum of squared K-weighted samples of each finished 100 ms hop, oldest first. */
    private var hopSums = DoubleArray(INITIAL_HOPS)
    private var hopCount = 0
    private var currentSum = 0.0
    private var currentFrames = 0
    private var isBroken = false

    /** Adds [frames] frames of interleaved samples (all [channels] per frame) from [samples]. */
    fun push(samples: FloatArray, frames: Int) {
        if (isBroken) return
        var base = 0
        for (f in 0 until frames) {
            var energy = 0.0
            for (c in 0 until channels) {
                val y = filters[c].process(samples[base + c].toDouble())
                energy += weights[c] * y * y
            }
            base += channels
            currentSum += energy
            if (++currentFrames == hopFrames) finishHop()
        }
    }

    /** The decoder sent a chunk with a different channel count: the measurement cannot be trusted. */
    fun markBroken() {
        isBroken = true
    }

    /**
     * The song's integrated loudness in LUFS; null when it is silent (no block above −70 LUFS),
     * shorter than one 400 ms block, or the audio held NaN or infinite samples. Never NaN.
     */
    fun integratedLufs(): Double? {
        if (isBroken) return null
        val blockCount = hopCount - HOPS_PER_BLOCK + 1
        if (blockCount <= 0) return null
        val blockFrames = (HOPS_PER_BLOCK * hopFrames).toDouble()
        val blockEnergies = DoubleArray(blockCount) { b ->
            var sum = 0.0
            for (h in b until b + HOPS_PER_BLOCK) sum += hopSums[h]
            sum / blockFrames
        }
        if (blockEnergies.any { !it.isFinite() }) return null

        val absoluteThreshold = energyOf(ABSOLUTE_GATE_LUFS)
        val aboveAbsolute = blockEnergies.filter { it > absoluteThreshold }
        if (aboveAbsolute.isEmpty()) return null
        val relativeThreshold = aboveAbsolute.average() * RELATIVE_GATE_FACTOR
        val gated = aboveAbsolute.filter { it > relativeThreshold }
        if (gated.isEmpty()) return null
        val lufs = lufsOf(gated.average())
        return if (lufs.isFinite()) lufs else null
    }

    private fun finishHop() {
        if (hopCount == hopSums.size) hopSums = hopSums.copyOf(hopSums.size * 2)
        hopSums[hopCount++] = currentSum
        currentSum = 0.0
        currentFrames = 0
    }

    /**
     * The BS.1770 pre-filter: a high shelf (the head's effect) then the RLB high-pass, each a
     * biquad in transposed direct form II, in double precision so the 38 Hz high-pass stays exact.
     */
    private class KWeighting(sampleRate: Int) {
        private val shelf: DoubleArray
        private val highPass: DoubleArray
        private var s1 = 0.0
        private var s2 = 0.0
        private var h1 = 0.0
        private var h2 = 0.0

        init {
            val (shelfB, shelfA) = highShelf(sampleRate)
            val (passB, passA) = highPass(sampleRate)
            shelf = shelfB + shelfA.copyOfRange(1, 3)
            highPass = passB + passA.copyOfRange(1, 3)
        }

        fun process(x: Double): Double {
            val y1 = shelf[0] * x + s1
            s1 = shelf[1] * x - shelf[3] * y1 + s2
            s2 = shelf[2] * x - shelf[4] * y1
            val y2 = highPass[0] * y1 + h1
            h1 = highPass[1] * y1 - highPass[3] * y2 + h2
            h2 = highPass[2] * y1 - highPass[4] * y2
            return y2
        }
    }

    companion object {
        /** Saved with each song; bump when the meter changes so the songs are measured again. */
        const val VERSION = 1

        const val ABSOLUTE_GATE_LUFS = -70.0
        private const val RELATIVE_GATE_LU = -10.0
        private val RELATIVE_GATE_FACTOR = 10.0.pow(RELATIVE_GATE_LU / 10.0)
        private const val LOUDNESS_OFFSET = -0.691
        private const val HOP_SECONDS = 0.1
        private const val HOPS_PER_BLOCK = 4
        private const val INITIAL_HOPS = 4096
        private const val SURROUND_WEIGHT = 1.41
        private const val LFE_INDEX = 3

        // libebur128's analog prototypes of the two BS.1770 filters.
        private const val SHELF_HZ = 1681.974450955533
        private const val SHELF_GAIN_DB = 3.999843853973347
        private const val SHELF_Q = 0.7071752369554196
        private const val SHELF_VB_EXPONENT = 0.4996667741545416
        private const val HIGH_PASS_HZ = 38.13547087602444
        private const val HIGH_PASS_Q = 0.5003270373238773

        fun lufsOf(meanEnergy: Double): Double = LOUDNESS_OFFSET + 10.0 * log10(meanEnergy)

        private fun energyOf(lufs: Double): Double = 10.0.pow((lufs - LOUDNESS_OFFSET) / 10.0)

        /** Stage 1 coefficients (b, a with a0 = 1) for [sampleRate]. */
        fun highShelf(sampleRate: Int): Pair<DoubleArray, DoubleArray> {
            val k = tan(PI * SHELF_HZ / sampleRate)
            val vh = 10.0.pow(SHELF_GAIN_DB / 20.0)
            val vb = vh.pow(SHELF_VB_EXPONENT)
            val a0 = 1.0 + k / SHELF_Q + k * k
            val b = doubleArrayOf(
                (vh + vb * k / SHELF_Q + k * k) / a0,
                2.0 * (k * k - vh) / a0,
                (vh - vb * k / SHELF_Q + k * k) / a0,
            )
            val a = doubleArrayOf(1.0, 2.0 * (k * k - 1.0) / a0, (1.0 - k / SHELF_Q + k * k) / a0)
            return b to a
        }

        /** Stage 2 (RLB high-pass) coefficients (b, a with a0 = 1) for [sampleRate]. */
        fun highPass(sampleRate: Int): Pair<DoubleArray, DoubleArray> {
            val k = tan(PI * HIGH_PASS_HZ / sampleRate)
            val a0 = 1.0 + k / HIGH_PASS_Q + k * k
            val b = doubleArrayOf(1.0, -2.0, 1.0)
            val a = doubleArrayOf(1.0, 2.0 * (k * k - 1.0) / a0, (1.0 - k / HIGH_PASS_Q + k * k) / a0)
            return b to a
        }

        fun channelWeights(channels: Int): DoubleArray = DoubleArray(channels) { c ->
            when {
                channels == 4 -> if (c < 2) 1.0 else SURROUND_WEIGHT
                channels == 5 -> if (c < 3) 1.0 else SURROUND_WEIGHT
                channels >= 6 && c == LFE_INDEX -> 0.0
                c > LFE_INDEX -> SURROUND_WEIGHT
                else -> 1.0
            }
        }
    }
}
