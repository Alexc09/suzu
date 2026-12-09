package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.BASSES
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.DETAILS
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NOTES
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NO_CHORD_STATE
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.STATES
import kotlin.math.ln
import kotlin.math.ln1p

/** Frames [start] until [end] with one state (root and family) and one bass ([TsumugiVocabulary.NO_BASS] without a chord). */
data class StateSegment(val start: Int, val end: Int, val state: Int, val bass: Int)

/**
 * The best row of chords for a piece of music: Tsumugi's semi-Markov decoder (semi_crf.py, MIT, LICENCES.md) with the
 * settings of its config.json. A chord runs from one candidate of the [grid] to another. Its score is what the network
 * heard in its frames, how common its length and its place in the bar are, and how well it follows the chord before it.
 *
 * A segment starts with a new chord, with only a new bass, or as the rest of a chord that is longer than [MAX_BEATS].
 * Memory: 4 bytes × candidates × kept states × 12 basses.
 */
class ChordSearch(
    private val grid: ChordGrid,
    private val tables: TsumugiTables,
    detail: FloatArray,
    heard: ChordProbabilities,
    /** The key's major tonic, 0 when the key is not known. */
    private val tonic: Int,
    private val stopIfCancelled: () -> Unit,
) {
    private val frames = heard.frames
    private val candidates = grid.candidates
    private val last = candidates.size - 1

    private val families = stateProbabilities(detail, frames)

    /** The states that are likely somewhere; "no chord" is always there, as the last one. */
    private val kept: IntArray = (0 until NO_CHORD_STATE).filter { state ->
        (0 until frames).any { families[it * STATES + state] >= KEPT_FROM }
    }.toIntArray() + NO_CHORD_STATE
    private val states = kept.size
    private val cells = states * NOTES

    // Scores added up from the piece's start to each candidate.
    private val chordSum = summed(states) { f, k -> ln(maxOf(families[f * STATES + kept[k]].toDouble(), LEAST)) }
    private val bassSum = summed(NOTES) { f, b -> ln(maxOf(heard.bass[f * BASSES + b].toDouble(), LEAST)) }
    private val staySum = DoubleArray(last + 1)

    /** What a segment that starts at a candidate with a new chord, or without one, gets from the heard changes. */
    private val newChord = DoubleArray(last + 1)
    private val sameChord = DoubleArray(last + 1)

    private val follows = DoubleArray(states * states)

    /** Per state and bass: the cost of a bass that is not in the chord, and how common the bass is in such chords. */
    private val strangeBass = DoubleArray(cells)
    private val bassPrior = DoubleArray(cells)

    // Per candidate: how the best segment that ends there began, as (candidates back · 4 + kind of start);
    // "long" looks only at segments of LONG_BEATS or more.
    private val came = Array(last + 1) { ShortArray(if (it == 0) 0 else cells) }
    private val cameLong = Array(last + 1) { ShortArray(if (it == 0) 0 else cells) }

    // Per candidate and state: where a new chord came from (its cell), and the best and second best bass before it.
    private val cellBefore = Array(last + 1) { IntArray(states) }
    private val bestBass = Array(last + 1) { ByteArray(states) }
    private val secondBass = Array(last + 1) { ByteArray(states) }

    init {
        addUpChanges(heard.boundary)
        for (from in 0 until states) for (to in 0 until states) {
            follows[from * states + to] = if (from == to) NEVER else tables.follows[inKey(kept[from]) * STATES + inKey(kept[to])].toDouble()
        }
        for (k in 0 until states - 1) for (bass in 0 until NOTES) {
            val family = kept[k] / NOTES
            val root = kept[k] % NOTES
            if (!tables.hasTone(TsumugiVocabulary.MEMBERS[family][0], root, bass)) strangeBass[k * NOTES + bass] = STRANGE_BASS_COST
            bassPrior[k * NOTES + bass] = BASS_PRIOR_WEIGHT * TsumugiVocabulary.equalRoots(family, root).maxOf { equal ->
                tables.bassInterval[family * NOTES + (bass - equal + NOTES) % NOTES]
            }
        }
    }

    fun find(): List<StateSegment> {
        val ends = search()
        return trace(ends)
    }

    private fun inKey(state: Int): Int =
        if (state == NO_CHORD_STATE) state else state / NOTES * NOTES + (state % NOTES - tonic + NOTES) % NOTES

    private inline fun summed(width: Int, score: (Int, Int) -> Double): DoubleArray {
        val sums = DoubleArray((last + 1) * width)
        val running = DoubleArray(width)
        for (c in 1..last) {
            for (f in candidates[c - 1] until candidates[c]) for (i in 0 until width) running[i] += score(f, i)
            System.arraycopy(running, 0, sums, c * width, width)
        }
        return sums
    }

    private fun addUpChanges(boundary: FloatArray) {
        val change = { f: Int -> -ln(boundary[f].toDouble().coerceIn(LEAST_CHANGE, 1 - LEAST_CHANGE)) }
        val stay = { f: Int -> -ln1p(-boundary[f].toDouble().coerceIn(LEAST_CHANGE, 1 - LEAST_CHANGE)) }
        var sum = 0.0
        var c = 0
        for (f in 0..frames) {
            if (candidates[c] == f) {
                staySum[c] = sum
                // The frame where a segment starts pays for the change (a new chord) and not for staying.
                val after = if (f < frames) sum + stay(f) else sum
                val at = minOf(f, frames - 1)
                newChord[c] = after - if (f > 0) change(at) else 0.0
                sameChord[c] = after - if (f > 0) stay(at) else 0.0
                c++
            }
            if (f < frames) sum += stay(f)
        }
    }

    private fun basses(state: Int): Int = if (state == states - 1) 1 else NOTES

    /** Fills the arrays that say where each segment came from. Returns the scores at the piece's end. */
    private fun search(): DoubleArray {
        // The starts at the last REACH candidates, in a ring, for the three kinds of start.
        val starts = Array(KINDS) { Array(REACH) { DoubleArray(cells) { NEVER } } }
        for (k in 0 until states) for (b in 0 until basses(k)) starts[NEW_CHORD][0][k * NOTES + b] = newChord[0] + bassPrior[k * NOTES + b]
        val end = DoubleArray(cells)
        val endLong = DoubleArray(cells)
        for (j in 1..last) {
            if (j % CHECK_EVERY == 0) stopIfCancelled()
            end.fill(NEVER)
            endLong.fill(NEVER)
            for (i in maxOf(0, j - REACH) until j) {
                val beats = grid.beatAt[j] - grid.beatAt[i]
                if (beats <= MAX_BEATS || i == j - 1) addSegments(i, j, beats, starts, end, endLong)
            }
            for (cell in 0 until cells) {
                end[cell] -= staySum[j]
                endLong[cell] -= staySum[j]
            }
            if (j < last) startSegments(j, end, endLong, starts)
        }
        return end
    }

    /** The segments from candidate [i] to [j]. */
    private fun addSegments(i: Int, j: Int, beats: Double, starts: Array<Array<DoubleArray>>, end: DoubleArray, endLong: DoubleArray) {
        val length = ChordGrid.lengthStep(beats)
        val chordLength = LENGTH_WEIGHT * tables.chordLength[length]
        val bassLength = LENGTH_WEIGHT * tables.bassLength[length]
        val isLong = beats >= LONG_BEATS
        val afterChord = starts[NEW_CHORD][i % REACH]
        val afterBass = starts[NEW_BASS][i % REACH]
        val goingOn = starts[GOING_ON][i % REACH]
        val back = (j - i) * KINDS_STEP
        for (k in 0 until states) {
            val chord = chordSum[j * states + k] - chordSum[i * states + k]
            for (b in 0 until basses(k)) {
                val cell = k * NOTES + b
                var score = afterChord[cell] + chordLength
                var kind = NEW_CHORD
                if (afterBass[cell] + bassLength > score) {
                    score = afterBass[cell] + bassLength
                    kind = NEW_BASS
                }
                if (goingOn[cell] > score) {
                    score = goingOn[cell]
                    kind = GOING_ON
                }
                score += chord
                if (k != states - 1) score += bassSum[j * NOTES + b] - bassSum[i * NOTES + b]
                if (score > end[cell]) {
                    end[cell] = score
                    came[j][cell] = (back + kind).toShort()
                }
                if (isLong && score > endLong[cell]) {
                    endLong[cell] = score
                    cameLong[j][cell] = (back + kind).toShort()
                }
            }
        }
    }

    /** The scores of segments that start at candidate [j], from the segments that end there. */
    private fun startSegments(j: Int, end: DoubleArray, endLong: DoubleArray, starts: Array<Array<DoubleArray>>) {
        val afterChord = starts[NEW_CHORD][j % REACH].apply { fill(NEVER) }
        val afterBass = starts[NEW_BASS][j % REACH].apply { fill(NEVER) }
        val goingOn = starts[GOING_ON][j % REACH].apply { fill(NEVER) }
        val place = grid.placeAt[j]
        val best = DoubleArray(states)
        for (k in 0 until states) {
            var first = NEVER
            var second = NEVER
            var firstBass = 0
            var nextBass = 0
            for (b in 0 until basses(k)) {
                val score = end[k * NOTES + b]
                if (score > first) {
                    second = first
                    nextBass = firstBass
                    first = score
                    firstBass = b
                } else if (score > second) {
                    second = score
                    nextBass = b
                }
            }
            best[k] = first
            bestBass[j][k] = firstBass.toByte()
            secondBass[j][k] = nextBass.toByte()
            for (b in 0 until basses(k)) {
                val cell = k * NOTES + b
                goingOn[cell] = endLong[cell] + sameChord[j]
                if (k == states - 1) continue
                val before = if (b == firstBass) second else first
                afterBass[cell] = before - BASS_CHANGE_COST - strangeBass[cell] + bassPrior[cell] + tables.bassPlace[place] + sameChord[j]
            }
        }
        for (k in 0 until states) {
            var most = NEVER
            var from = 0
            for (p in 0 until states) {
                val score = best[p] + follows[p * states + k]
                if (score > most) {
                    most = score
                    from = p
                }
            }
            cellBefore[j][k] = from * NOTES + bestBass[j][from]
            val score = most - CHORD_CHANGE_COST + tables.chordPlace[place] + newChord[j]
            for (b in 0 until basses(k)) afterChord[k * NOTES + b] = score + bassPrior[k * NOTES + b]
        }
    }

    /** The best way back from the piece's end. */
    private fun trace(ends: DoubleArray): List<StateSegment> {
        val found = ArrayDeque<StateSegment>()
        var cell = ends.indices.filter { it % NOTES < basses(it / NOTES) }.maxBy { ends[it] }
        var j = last
        var isLong = false
        while (j > 0) {
            val step = (if (isLong) cameLong else came)[j][cell].toInt()
            val i = j - step / KINDS_STEP
            check(i < j) { "The chord search found no way back" }
            val k = cell / NOTES
            val state = kept[k]
            val bass = if (state == NO_CHORD_STATE) TsumugiVocabulary.NO_BASS else cell % NOTES
            val next = found.firstOrNull()
            if (next != null && next.state == state && next.bass == bass) {
                found[0] = next.copy(start = candidates[i])
            } else {
                found.addFirst(StateSegment(candidates[i], candidates[j], state, bass))
            }
            isLong = false
            if (i > 0) {
                when (step % KINDS_STEP) {
                    NEW_CHORD -> cell = cellBefore[i][k]
                    NEW_BASS -> cell = k * NOTES + if (bestBass[i][k].toInt() == cell % NOTES) secondBass[i][k] else bestBass[i][k]
                    else -> isLong = true
                }
            }
            j = i
        }
        return found
    }

    private companion object {
        const val NEW_CHORD = 0
        const val NEW_BASS = 1
        const val GOING_ON = 2
        const val KINDS = 3
        const val KINDS_STEP = 4

        /** The candidates a segment can span. */
        const val REACH = 200
        const val CHECK_EVERY = 64
        const val NEVER = -1e9

        // Tsumugi's settings: model/config.json, and Params in semi_crf.py for those that are not in it.
        const val MAX_BEATS = 8.0
        const val LONG_BEATS = 4.0
        const val LENGTH_WEIGHT = 2.0
        const val CHORD_CHANGE_COST = 8.0
        const val BASS_CHANGE_COST = 2.0
        const val STRANGE_BASS_COST = 8.0
        const val BASS_PRIOR_WEIGHT = 0.5
        const val KEPT_FROM = 0.01f
        const val LEAST = 1e-6
        const val LEAST_CHANGE = 1e-4

        /** Per frame the probability of each state; the spellings of one aug or dim7 chord all get their sum. */
        fun stateProbabilities(detail: FloatArray, frames: Int): FloatArray {
            val states = FloatArray(frames * STATES)
            val symmetric = TsumugiVocabulary.MEMBERS.indices.filter { TsumugiVocabulary.equalRoots(it, 0).size > 1 }
            val sums = FloatArray(NOTES)
            for (f in 0 until frames) {
                val row = f * STATES
                for (i in 0 until DETAILS) states[row + TsumugiVocabulary.STATE_OF[i]] += detail[f * DETAILS + i]
                for (family in symmetric) {
                    val first = row + family * NOTES
                    for (root in 0 until NOTES) {
                        sums[root] = 0f
                        for (equal in TsumugiVocabulary.equalRoots(family, root)) sums[root] += states[first + equal]
                    }
                    System.arraycopy(sums, 0, states, first, NOTES)
                }
            }
            return states
        }
    }
}
