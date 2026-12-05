package dev.musicplayer.music_player.sound

/**
 * A chain of biquad filters run one after another on every channel, in transposed direct form II
 * with double-precision state (float state hisses and drifts on low shelves at 44.1 kHz).
 */
class FilterCascade(
    private val stages: List<BiquadCoefficients>,
    private val channelCount: Int,
) {
    private val stageCount = stages.size
    private val b0 = DoubleArray(stageCount) { stages[it].b0 }
    private val b1 = DoubleArray(stageCount) { stages[it].b1 }
    private val b2 = DoubleArray(stageCount) { stages[it].b2 }
    private val a1 = DoubleArray(stageCount) { stages[it].a1 }
    private val a2 = DoubleArray(stageCount) { stages[it].a2 }

    /** The two delay values of each stage and channel, at [stage * channelCount + channel]. */
    private val state1 = DoubleArray(stageCount * channelCount)
    private val state2 = DoubleArray(stageCount * channelCount)

    val isEmpty: Boolean get() = stageCount == 0

    /** Filters one sample of [channel] and returns the result. */
    fun process(sample: Double, channel: Int): Double {
        var x = sample
        var index = channel
        for (stage in 0 until stageCount) {
            val y = b0[stage] * x + state1[index]
            state1[index] = b1[stage] * x - a1[stage] * y + state2[index]
            state2[index] = b2[stage] * x - a2[stage] * y
            x = y
            index += channelCount
        }
        return x
    }

    /** Filters a whole frame (one sample per channel) in place. */
    fun processFrame(frame: DoubleArray) {
        for (channel in 0 until channelCount) frame[channel] = process(frame[channel], channel)
    }

    /** Silence in the filters' memory, for a seek or a new stream. */
    fun reset() {
        state1.fill(0.0)
        state2.fill(0.0)
    }

    /**
     * Starts from [other]'s memory when both have the same number of stages and channels. A curve
     * change usually moves one filter a little, so the old memory is close to right and the
     * crossfade to the new curve has almost nothing to hide.
     */
    fun copyStateFrom(other: FilterCascade) {
        if (other.stageCount != stageCount || other.channelCount != channelCount) return
        other.state1.copyInto(state1)
        other.state2.copyInto(state2)
    }
}
