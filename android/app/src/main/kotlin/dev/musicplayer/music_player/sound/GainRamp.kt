package dev.musicplayer.music_player.sound

/**
 * A gain that glides to each new value in a straight line over [rampFrames] frames, so a preamp
 * or levelling change is never heard as a click.
 */
class GainRamp(private val rampFrames: Int, initialGain: Double = 1.0) {
    var current: Double = initialGain
        private set
    private var target = initialGain
    private var step = 0.0
    private var framesLeft = 0

    /** Starts gliding from wherever the gain is now. */
    fun glideTo(newTarget: Double) {
        if (newTarget == target) return
        target = newTarget
        framesLeft = maxOf(1, rampFrames)
        step = (target - current) / framesLeft
    }

    /** Jumps straight to [gain], for a fresh start where nothing is playing yet. */
    fun jumpTo(gain: Double) {
        target = gain
        current = gain
        framesLeft = 0
    }

    /** The gain for the next frame. */
    fun next(): Double {
        if (framesLeft > 0) {
            framesLeft--
            current = if (framesLeft == 0) target else current + step
        }
        return current
    }
}
