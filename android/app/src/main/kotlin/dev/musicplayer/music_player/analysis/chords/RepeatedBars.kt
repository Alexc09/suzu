package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.BASSES
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.DETAILS
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NOTES
import kotlin.math.abs
import kotlin.math.sqrt

/**
 * Bars that repeat each other, also in another key, share what the network heard in them (Tsumugi's repeat.py, MIT,
 * LICENCES.md). Two bars match when they sound alike and the two bars on each side of them do too.
 */
class RepeatedBars(private val tables: TsumugiTables) {
    private class Bar(val start: Int, val end: Int)

    /** The detail probabilities of [heard] with every bar mixed with the bars that repeat it. [downbeats] in seconds. */
    fun share(heard: ChordProbabilities, downbeats: DoubleArray, stopIfCancelled: () -> Unit): FloatArray {
        val starts = downbeats.map { Math.rint(it * ChordGrid.FRAME_RATE).toInt() }.filter { it in 0 until heard.frames }
        val bars = starts.zipWithNext { a, b -> Bar(a, b) }.filter { it.end > it.start }
        if (bars.size < 2 * CONTEXT_BARS + 2) return heard.detail
        val alike = similarities(bars, heard, stopIfCancelled)
        val shared = heard.detail.copyOf()
        for (a in bars.indices) {
            stopIfCancelled()
            mix(heard, bars, a, alike, shared)
        }
        return shared
    }

    private fun mix(heard: ChordProbabilities, bars: List<Bar>, a: Int, alike: Array<FloatArray>, shared: FloatArray) {
        val bar = bars[a]
        val length = bar.end - bar.start
        val sum = FloatArray(length * DETAILS)
        var weights = 0f
        for (b in bars.indices) {
            if (abs(a - b) < MIN_DISTANCE) continue
            var shift = 0
            var context = -1f
            for (s in 0 until NOTES) {
                val value = contextOf(alike[s], bars.size, a, b)
                if (value > context) {
                    context = value
                    shift = s
                }
            }
            if (context < CONTEXT_MIN || alike[shift][a * bars.size + b] < BAR_MIN) continue
            val other = bars[b]
            for (f in 0 until length) {
                val place = f.toDouble() / length
                val from = Math.rint(other.start + place * (other.end - other.start)).toInt().coerceIn(0, heard.frames - 1)
                addMovedUp(heard.detail, from * DETAILS, shift, context, sum, f * DETAILS)
            }
            weights += context
        }
        if (weights == 0f) return
        for (i in sum.indices) {
            val at = bar.start * DETAILS + i
            shared[at] = (shared[at] + SHARE * sum[i]) / (1 + SHARE * weights)
        }
    }

    /** Adds one row of detail probabilities × [weight], its roots [shift] semitones higher. */
    private fun addMovedUp(from: FloatArray, fromRow: Int, shift: Int, weight: Float, to: FloatArray, toRow: Int) {
        for (first in 0 until TsumugiVocabulary.NO_CHORD_DETAIL step NOTES) {
            for (root in 0 until NOTES) {
                val moved = if (root + shift < NOTES) root + shift else root + shift - NOTES
                to[toRow + first + moved] += weight * from[fromRow + first + root]
            }
        }
        to[toRow + DETAILS - 1] += weight * from[fromRow + DETAILS - 1]
    }

    /** How alike the bars around bars [a] and [b] are, on average. */
    private fun contextOf(alike: FloatArray, bars: Int, a: Int, b: Int): Float {
        var sum = 0f
        var count = 0
        for (d in -CONTEXT_BARS..CONTEXT_BARS) {
            if (d == 0 || minOf(a, b) + d < 0 || maxOf(a, b) + d >= bars) continue
            sum += alike[(a + d) * bars + b + d]
            count++
        }
        return if (count == 0) 0f else sum / count
    }

    /** For every shift up of the second bar (0..11 semitones): how alike each two bars are, at a · bars + b. */
    private fun similarities(bars: List<Bar>, heard: ChordProbabilities, stopIfCancelled: () -> Unit): Array<FloatArray> {
        val sounds = Array(bars.size) { describe(bars[it], heard) }
        return Array(NOTES) { shift ->
            stopIfCancelled()
            FloatArray(bars.size * bars.size) { pair ->
                val a = sounds[pair / bars.size]
                val b = sounds[pair % bars.size]
                var sum = 0f
                for (row in 0 until SLOTS * WIDTH step WIDTH) {
                    for (note in 0 until NOTES) {
                        val lower = if (note >= shift) note - shift else note - shift + NOTES
                        sum += a[row + note] * b[row + lower] + a[row + NOTES + note] * b[row + NOTES + lower]
                    }
                    sum += a[row + WIDTH - 1] * b[row + WIDTH - 1]
                }
                sum / SLOTS
            }
        }
    }

    /** A bar as [SLOTS] rows of the notes its chords have and its bass, each row of length 1. */
    private fun describe(bar: Bar, heard: ChordProbabilities): FloatArray {
        val sound = FloatArray(SLOTS * WIDTH)
        for (slot in 0 until SLOTS) {
            val from = edge(bar, slot)
            val to = maxOf(edge(bar, slot + 1), from + 1)
            val details = FloatArray(DETAILS)
            val row = slot * WIDTH
            for (f in from until to) {
                for (i in details.indices) details[i] += heard.detail[f * DETAILS + i] / (to - from)
                for (i in 0 until BASSES) sound[row + NOTES + i] += heard.bass[f * BASSES + i] / (to - from) * BASS_WEIGHT
            }
            for (i in 0 until TsumugiVocabulary.NO_CHORD_DETAIL) for (note in 0 until NOTES) {
                if (tables.hasTone(i / NOTES, i % NOTES, note)) sound[row + note] += details[i]
            }
            scaleToOne(sound, row, NOTES)
            scaleToOne(sound, row, WIDTH)
        }
        return sound
    }

    private fun edge(bar: Bar, slot: Int): Int = Math.rint(bar.start + slot * (bar.end - bar.start).toDouble() / SLOTS).toInt()

    private fun scaleToOne(values: FloatArray, from: Int, count: Int) {
        var squares = 0f
        for (i in from until from + count) squares += values[i] * values[i]
        val length = sqrt(squares) + 1e-6f
        for (i in from until from + count) values[i] /= length
    }

    private companion object {
        const val SLOTS = 8
        const val WIDTH = NOTES + BASSES
        const val BASS_WEIGHT = 0.7f

        /** How much a bar hears the bars that repeat it, and how alike they and their surroundings must be. */
        const val SHARE = 0.5f
        const val CONTEXT_BARS = 2
        const val CONTEXT_MIN = 0.9f
        const val BAR_MIN = 0.75f
        const val MIN_DISTANCE = 2
    }
}
