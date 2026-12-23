package dev.musicplayer.music_player.analysis.chords

import kotlin.math.abs
import kotlin.math.exp

/** [label] from [start] to [end], in seconds. */
data class Segment(val start: Double, val end: Double, val label: Int)

/** Turns the network's answer per frame into chords that start when the music changes. */
object ChordTiming {
    /** Shorter chords are dropped. */
    private const val MIN_CHORD = 0.5

    /** How far a change may move to reach a beat or the middle between two beats. */
    private const val SNAP_REACH = 0.3

    /** How fast a beat further away loses against a nearer one. */
    private const val SNAP_WIDTH = 0.2

    /** Chords shorter than this after the move are gone. */
    private const val MIN_AFTER_SNAP = 0.05

    /** Equal neighbours as one. Frame i is centred on i · [frameSeconds], so it starts half a frame earlier. */
    fun segments(labels: IntArray, frameSeconds: Double, seconds: Double): List<Segment> {
        val out = ArrayList<Segment>()
        val frames = labels.indices.firstOrNull { it * frameSeconds >= seconds } ?: labels.size
        var first = 0
        while (first < frames) {
            var last = first
            while (last + 1 < frames && labels[last + 1] == labels[first]) last++
            out.add(
                Segment(
                    maxOf(0.0, (first - 0.5) * frameSeconds),
                    minOf((last + 1) * frameSeconds, seconds) - frameSeconds / 2,
                    labels[first],
                ),
            )
            first = last + 1
        }
        return out
    }

    fun merge(segments: List<Segment>): List<Segment> {
        val out = ArrayList<Segment>()
        for (segment in segments) {
            val last = out.lastOrNull()
            if (last?.label == segment.label) out[out.lastIndex] = last.copy(end = segment.end) else out.add(segment)
        }
        return out
    }

    /** A dropped chord's time goes to the chord after it; given to the one before, the next chord would start late. */
    fun dropShort(segments: List<Segment>): List<Segment> {
        val out = ArrayList<Segment>()
        var held: Double? = null
        for (segment in segments) {
            if (segment.end - segment.start < MIN_CHORD) {
                held = held ?: segment.start
                if (segment.end - held < MIN_CHORD) continue
            }
            out.add(segment.copy(start = held ?: segment.start))
            held = null
        }
        if (out.isEmpty()) return segments.takeLast(1).map { it.copy(start = segments.first().start) }
        out[out.lastIndex] = out.last().copy(end = segments.last().end)
        return merge(out)
    }

    /** Where a change may move to: the beats and the middle between each two, in order. The first beats give its start. */
    fun grid(beats: DoubleArray): DoubleArray {
        if (beats.isEmpty()) return beats
        val places = DoubleArray(2 * beats.size - 1) { i ->
            if (i % 2 == 0) beats[i / 2] else (beats[i / 2] + beats[i / 2 + 1]) / 2
        }
        return places.apply { sort() }
    }

    /** Moves each change to the beat or half beat nearby where the notes change most ([change] at a time in seconds). */
    fun snap(segments: List<Segment>, beats: DoubleArray, change: (Double) -> Double): List<Segment> {
        if (segments.isEmpty()) return segments
        val grid = grid(beats)
        val changes = DoubleArray(grid.size) { Double.NaN }
        fun score(i: Int, time: Double): Double {
            if (changes[i].isNaN()) changes[i] = change(grid[i])
            val distance = (grid[i] - time) / SNAP_WIDTH
            return changes[i] * exp(-distance * distance)
        }
        fun near(time: Double): IntRange {
            var first = grid.binarySearch(time).let { if (it < 0) -it - 1 else it }
            var last = first - 1
            while (first > 0 && abs(grid[first - 1] - time) <= SNAP_REACH) first--
            while (last + 1 < grid.size && abs(grid[last + 1] - time) <= SNAP_REACH) last++
            return first..last
        }
        val starts = segments.mapIndexed { index, segment ->
            val near = if (index == 0) IntRange.EMPTY else near(segment.start)
            near.maxByOrNull { score(it, segment.start) }?.let { grid[it] } ?: segment.start
        }
        return merge(
            segments.mapIndexed { i, segment -> Segment(starts[i], starts.getOrNull(i + 1) ?: segment.end, segment.label) }
                .filter { it.end - it.start > MIN_AFTER_SNAP },
        )
    }
}
