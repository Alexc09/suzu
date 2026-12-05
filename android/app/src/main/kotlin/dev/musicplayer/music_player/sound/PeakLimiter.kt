package dev.musicplayer.music_player.sound

import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.roundToInt

/**
 * A look-ahead peak limiter that never lets a sample past [ceiling]. Boosts from the equalizer or
 * the loudness levelling can push a song over full scale; this turns those peaks down smoothly
 * instead of letting them clip.
 *
 * How the guarantee holds: each frame gets the gain it needs on its own (ceiling / its peak).
 * The smallest of those over the last L+1 frames is held, may only rise slowly (release) and drops
 * at once, then is averaged over L frames. The output is the input delayed by L frames times that
 * average. Every value in the average was at most the delayed frame's own needed gain, so the
 * average is too, and the output stays at or under the ceiling. A last clamp only catches float
 * rounding.
 */
class PeakLimiter(
    sampleRateHz: Int,
    private val channelCount: Int,
    private val ceiling: Double = FULL_SCALE,
    lookAheadSeconds: Double = LOOK_AHEAD_SECONDS,
    releaseSeconds: Double = RELEASE_SECONDS,
) {
    /** L: how many frames the output lags the input. */
    val delayFrames: Int = maxOf(1, (lookAheadSeconds * sampleRateHz).roundToInt())

    /** Each frame the held gain may rise by this fraction of the way back up. */
    private val releasePerFrame = 1.0 - exp(-1.0 / (releaseSeconds * sampleRateHz))

    private val delayLine = DoubleArray(delayFrames * channelCount)
    private var delayPosition = 0

    /** Sliding minimum over the last L+1 needed gains: frame numbers and gains, rising. */
    private val holdWindowSize = delayFrames + 1
    private val minimumFrames = LongArray(holdWindowSize)
    private val minimumGains = DoubleArray(holdWindowSize)
    private var minimumHead = 0
    private var minimumCount = 0

    private var releasedGain = 1.0

    /** The last L released gains and their sum (recomputed once per lap so it never drifts). */
    private val averageWindow = DoubleArray(delayFrames) { 1.0 }
    private var averagePosition = 0
    private var averageSum = delayFrames.toDouble()

    private var frameNumber = 0L

    /** Frames still to skip at the start: they would be the delay line's empty start. */
    private var framesUntilOutput = delayFrames

    /**
     * Takes one frame and, once the delay line is full, writes the frame from L frames ago to
     * [output] and returns true. Returns false for the first L frames after a reset.
     */
    fun process(input: DoubleArray, output: DoubleArray): Boolean {
        val gain = smoothedGain(neededGain(input))
        val slot = delayPosition * channelCount
        for (channel in 0 until channelCount) {
            val delayed = delayLine[slot + channel]
            delayLine[slot + channel] = input[channel]
            output[channel] = (delayed * gain).coerceIn(-ceiling, ceiling)
        }
        delayPosition = (delayPosition + 1) % delayFrames
        frameNumber++
        if (framesUntilOutput > 0) {
            framesUntilOutput--
            return false
        }
        return true
    }

    /** How many frames are still inside the limiter after the last [process] call. */
    val pendingFrameCount: Int get() = delayFrames - framesUntilOutput

    /** Empties the limiter, for a seek or a new stream. */
    fun reset() {
        delayLine.fill(0.0)
        delayPosition = 0
        minimumHead = 0
        minimumCount = 0
        releasedGain = 1.0
        averageWindow.fill(1.0)
        averagePosition = 0
        averageSum = delayFrames.toDouble()
        frameNumber = 0
        framesUntilOutput = delayFrames
    }

    private fun neededGain(frame: DoubleArray): Double {
        var peak = 0.0
        for (channel in 0 until channelCount) peak = maxOf(peak, abs(frame[channel]))
        return if (peak <= ceiling) 1.0 else ceiling / peak
    }

    private fun smoothedGain(needed: Double): Double {
        val held = heldMinimum(needed)
        releasedGain = if (held < releasedGain) held else releasedGain + (held - releasedGain) * releasePerFrame
        averageSum += releasedGain - averageWindow[averagePosition]
        averageWindow[averagePosition] = releasedGain
        averagePosition++
        if (averagePosition == delayFrames) {
            averagePosition = 0
            averageSum = averageWindow.sum()
        }
        return minOf(1.0, averageSum / delayFrames)
    }

    /** Adds this frame's needed gain and returns the smallest of the last L+1 (a rising deque). */
    private fun heldMinimum(needed: Double): Double {
        val oldestKept = frameNumber - delayFrames
        while (minimumCount > 0 && minimumFrames[minimumHead] < oldestKept) {
            minimumHead = (minimumHead + 1) % holdWindowSize
            minimumCount--
        }
        while (minimumCount > 0 && minimumGains[slotOf(minimumCount - 1)] >= needed) minimumCount--
        val tail = slotOf(minimumCount)
        minimumFrames[tail] = frameNumber
        minimumGains[tail] = needed
        minimumCount++
        return minimumGains[minimumHead]
    }

    private fun slotOf(offset: Int): Int = (minimumHead + offset) % holdWindowSize

    companion object {
        /** 0 dBFS: 16-bit sound at unity gain never reaches it, so it is never touched. */
        const val FULL_SCALE = 1.0

        /** Long enough to turn down a peak smoothly, short enough not to be heard as a delay. */
        const val LOOK_AHEAD_SECONDS = 0.002

        /** How fast the gain comes back after a peak: slow enough not to pump. */
        const val RELEASE_SECONDS = 0.1
    }
}
