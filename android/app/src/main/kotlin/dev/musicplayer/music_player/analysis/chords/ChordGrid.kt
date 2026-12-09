package dev.musicplayer.music_player.analysis.chords

import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor

/**
 * Where chords may change in a piece of music, from its beats (Tsumugi's semi_crf.py, MIT, LICENCES.md): the beats cut
 * in halves, thirds and quarters, and the places where the network hears a change. Times are seconds from the piece's start.
 */
class ChordGrid(beats: DoubleArray, downbeats: DoubleArray, boundary: FloatArray, private val frames: Int) {
    private val beats: DoubleArray = extended(beats, frames / FRAME_RATE)
    private val placesInBar = placesInBar(this.beats, downbeats)

    /** The frames, rising from 0 to [frames], both included. */
    val candidates: IntArray = run {
        val isCandidate = BooleanArray(frames + 1)
        fun add(seconds: Double) {
            isCandidate[Math.rint(seconds * FRAME_RATE).toInt().coerceIn(0, frames)] = true
        }
        this.beats.forEach(::add)
        for (i in 0 until this.beats.size - 1) for (parts in 2..4) for (k in 1 until parts) {
            add(this.beats[i] + k.toDouble() / parts * (this.beats[i + 1] - this.beats[i]))
        }
        for (f in 1 until frames - 1) {
            if (boundary[f] >= boundary[f - 1] && boundary[f] > boundary[f + 1] && boundary[f] > HEARD_CHANGE) isCandidate[f] = true
        }
        isCandidate[0] = true
        isCandidate[frames] = true
        (0..frames).filter { isCandidate[it] }.toIntArray()
    }

    /** Each candidate's time in beats. */
    val beatAt = DoubleArray(candidates.size) { beatPosition(this.beats, candidates[it] / FRAME_RATE) }

    /** Each candidate's place in the bar: 4 beats × the places in a beat, then "before the first bar or no bars". */
    val placeAt = IntArray(candidates.size) { placeOf(beatAt[it]) }

    private fun placeOf(beat: Double): Int {
        var whole = floor(beat + 1e-6).toInt()
        val part = beat - whole
        // The last one, 1, is just before the next beat and counts as that beat.
        var nearest = PLACES_IN_BEAT.indices.minBy { abs(part - PLACES_IN_BEAT[it]) }
        if (abs(part - PLACES_IN_BEAT[nearest]) > PLACE_TOLERANCE) {
            nearest = OFF_GRID
        } else if (nearest == PLACES_IN_BEAT.size - 1) {
            whole++
            nearest = 0
        }
        val bar = placesInBar.getOrElse(whole) { -1 }
        return if (bar < 0) PLACES - 1 else bar * (OFF_GRID + 1) + nearest
    }

    companion object {
        const val FRAME_RATE = 25.0

        private val PLACES_IN_BEAT = doubleArrayOf(0.0, 0.25, 1 / 3.0, 0.5, 2 / 3.0, 0.75, 1.0)
        private const val OFF_GRID = 6
        private const val PLACE_TOLERANCE = 0.07
        const val PLACES = 4 * (OFF_GRID + 1) + 1

        /** The steps of a chord's length, in beats. */
        private val LENGTH_EDGES = doubleArrayOf(0.375, 0.625, 0.875, 1.25, 1.75, 2.5, 3.5, 5.0, 7.0, 10.0, 14.0)
        const val LENGTHS = 12
        private const val HEARD_CHANGE = 0.2f

        fun lengthStep(beats: Double): Int = LENGTH_EDGES.count { beats >= it }

        /** [seconds] in beats; before the first and after the last beat the middle beat length goes on. */
        fun beatPosition(beats: DoubleArray, seconds: Double): Double {
            if (seconds < beats.first()) return (seconds - beats.first()) / middleLength(beats)
            if (seconds > beats.last()) return beats.size - 1 + (seconds - beats.last()) / middleLength(beats)
            val found = beats.binarySearch(seconds)
            if (found >= 0) return found.toDouble()
            val next = -found - 1
            return next - 1 + (seconds - beats[next - 1]) / (beats[next] - beats[next - 1])
        }

        private fun middleLength(beats: DoubleArray): Double {
            val lengths = DoubleArray(beats.size - 1) { beats[it + 1] - beats[it] }.apply { sort() }
            return (lengths[(lengths.size - 1) / 2] + lengths[lengths.size / 2]) / 2
        }

        /** The beats, going on at the middle beat length to the piece's start and end. */
        private fun extended(beats: DoubleArray, seconds: Double): DoubleArray {
            val step = middleLength(beats)
            val before = maxOf(0, ceil(beats.first() / step).toInt())
            val after = maxOf(0, ceil((seconds - beats.last()) / step).toInt())
            return DoubleArray(before) { beats.first() - (before - it) * step } + beats + DoubleArray(after) { beats.last() + (it + 1) * step }
        }

        /** Each beat's place in its bar (0..3, later ones 3); -1 before the first downbeat. */
        private fun placesInBar(beats: DoubleArray, downbeats: DoubleArray): IntArray {
            val firsts = downbeats.map { down -> beats.indices.minBy { abs(down - beats[it]) } }.toSet()
            var last = -1
            return IntArray(beats.size) {
                if (it in firsts) last = it
                if (last < 0) -1 else minOf(it - last, 3)
            }
        }
    }
}
