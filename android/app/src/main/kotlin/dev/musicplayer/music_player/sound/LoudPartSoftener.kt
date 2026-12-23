package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.analysis.R128Loudness
import kotlin.math.exp
import kotlin.math.roundToInt

/** How "Soften loud parts" works. One place for its numbers; the tests compare them with others. */
data class SofteningRule(
    /**
     * How far above the target a part may get before it is turned down. Small, because levelling
     * puts the average of a song at the target, and loud parts weigh most in it: a chorus as long
     * as the verse is only 2 to 3 dB above the target, even when it is 8 dB above the verse. At 2 dB
     * such a chorus would hardly change.
     */
    val marginDb: Double = 0.5,
    /**
     * This many dB above the margin become 1 dB. At 2 the loud part still stands out; at 10 it turns
     * down only half a dB more, and a crescendo ends flat.
     */
    val ratio: Double = 4.0,
    /** The ratio comes in softly over this many dB around the margin, so it starts exactly at the target. */
    val kneeDb: Double = 1.0,
    /**
     * The loudness is a running average over about this long. At 0.4 s one drum hit in a quiet
     * part turns the sound after it down by 3 dB, at 1.5 s by 1 dB; at 3 s a chorus is 3 s old
     * before anything happens.
     */
    val averageSeconds: Double = 1.5,
    /** A loud part is then turned down over about this long. Longer only lets it stay loud longer. */
    val attackSeconds: Double = 0.5,
    /**
     * And the sound comes back up over about this long: longer than a bar, so it doesn't pump with
     * the beat, but at 6 s the verse after a chorus stays too soft for long.
     */
    val releaseSeconds: Double = 3.0,
) {
    /** How much a part that is [overDb] above the target is turned down; never below 0. */
    fun reductionDb(overDb: Double): Double {
        val kneeStartDb = marginDb - kneeDb / 2
        val intoKneeDb = overDb - kneeStartDb
        // Also for silence (minus infinity) and for a loudness that is no number.
        if (!(intoKneeDb > 0.0)) return 0.0
        val slope = 1.0 - 1.0 / ratio
        return if (intoKneeDb < kneeDb) slope * intoKneeDb * intoKneeDb / (2 * kneeDb) else slope * (overDb - marginDb)
    }
}

/**
 * "Soften loud parts": turns down the parts of a song that are louder than the levelling target and
 * never makes anything louder. It works on how loud the last moments were (K-weighted like
 * [R128Loudness]), not on single peaks; those are the [PeakLimiter]'s.
 *
 * It listens to the song as it is in the file, with only the file's own channels, because levelling
 * is worked out from the same sound: preamp, equalizer and effects don't change what counts as loud.
 * Every channel gets the same gain. The audio thread's; it never allocates after it is made.
 */
class LoudPartSoftener(
    sampleRateHz: Int,
    private val channelCount: Int,
    private val rule: SofteningRule = SofteningRule(),
) {
    private val channelWeights = R128Loudness.channelWeights(channelCount)
    private val weighting = FilterCascade(
        listOf(stageOf(R128Loudness.highShelf(sampleRateHz)), stageOf(R128Loudness.highPass(sampleRateHz))),
        channelCount,
    )

    /** The gain is worked out once per step and glides to it in between. */
    private val stepFrames = maxOf(1, (STEP_SECONDS * sampleRateHz).roundToInt())
    private val averagePerStep = partPerStep(rule.averageSeconds)
    private val attackPerStep = partPerStep(rule.attackSeconds)
    private val releasePerStep = partPerStep(rule.releaseSeconds)
    private val gain = GainRamp(stepFrames)

    private var isOn = false
    private var targetLufs = 0.0
    private var stepEnergy = 0.0
    private var framesInStep = 0
    private var averageEnergy = 0.0
    private var reductionDb = 0.0

    /** False: leave this out, the sound stays as it is. */
    val isActive: Boolean get() = isOn || gain.current != 1.0

    /** [targetLufs]: how loud the song may be in the file, before the levelling gain. */
    fun set(isOn: Boolean, targetLufs: Double) {
        this.targetLufs = targetLufs
        if (isOn == this.isOn) return
        this.isOn = isOn
        // On: listens from now on. Off: what was turned down glides back.
        forgetLoudness()
        gain.glideTo(1.0)
    }

    /** Another song or place: nothing heard so far counts. */
    fun reset() {
        forgetLoudness()
        gain.jumpTo(1.0)
    }

    /** Listens to one [frame] of the file's sound and returns the gain for it, at most 1. */
    fun next(frame: DoubleArray): Double {
        if (isOn) listenTo(frame)
        return gain.next()
    }

    private fun listenTo(frame: DoubleArray) {
        for (channel in 0 until channelCount) {
            val sample = weighting.process(frame[channel], channel)
            stepEnergy += channelWeights[channel] * sample * sample
        }
        if (++framesInStep == stepFrames) finishStep()
    }

    private fun finishStep() {
        val energy = stepEnergy / stepFrames
        stepEnergy = 0.0
        framesInStep = 0
        if (energy.isFinite()) {
            averageEnergy += (energy - averageEnergy) * averagePerStep
        } else {
            weighting.reset() // One bad sample would stay in the filters for ever.
        }
        val wantedDb = rule.reductionDb(R128Loudness.lufsOf(averageEnergy) - targetLufs)
        reductionDb += (wantedDb - reductionDb) * (if (wantedDb > reductionDb) attackPerStep else releasePerStep)
        if (reductionDb < INAUDIBLE_DB) reductionDb = 0.0
        gain.glideTo(SoundAudioProcessor.decibelsToGain(-reductionDb))
    }

    private fun forgetLoudness() {
        weighting.reset()
        stepEnergy = 0.0
        framesInStep = 0
        averageEnergy = 0.0
        reductionDb = 0.0
    }

    private companion object {
        /** As long as a preamp change glides; far shorter than the attack, so the steps can't be heard. */
        const val STEP_SECONDS = SoundAudioProcessor.GAIN_RAMP_SECONDS

        /** Less than this is taken as nothing, so the sound is exact again after a loud part. */
        const val INAUDIBLE_DB = 0.001

        /** The part of the way a value goes in one step to get 63% there in [seconds]. */
        fun partPerStep(seconds: Double): Double = 1.0 - exp(-STEP_SECONDS / seconds)

        fun stageOf(design: Pair<DoubleArray, DoubleArray>): BiquadCoefficients {
            val (b, a) = design
            return BiquadCoefficients(b0 = b[0], b1 = b[1], b2 = b[2], a1 = a[1], a2 = a[2])
        }
    }
}
