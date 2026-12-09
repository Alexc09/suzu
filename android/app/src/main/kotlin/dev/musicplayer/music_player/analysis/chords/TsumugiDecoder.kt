package dev.musicplayer.music_player.analysis.chords

import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.DETAILS
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NOTES
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NO_BASS
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NO_CHORD_DETAIL
import dev.musicplayer.music_player.analysis.chords.TsumugiVocabulary.NO_CHORD_STATE

/** Frames [start] until [end] with one root and quality ([detail]) and one [bass]. */
data class DetailSegment(val start: Int, val end: Int, val detail: Int, val bass: Int) {
    val root get() = detail % NOTES
    val quality get() = detail / NOTES
}

/** From the detailed network's probabilities to chords (Tsumugi's decode.py and chords.py, MIT, LICENCES.md). */
class TsumugiDecoder(private val tables: TsumugiTables) {
    private val repeated = RepeatedBars(tables)

    /**
     * The chords of a piece of music without gaps. [beats] and [downbeats] are in seconds from the piece's start;
     * [majorTonic] is the key's, a minor key's relative major, 0 when not known. [stopIfCancelled] may throw.
     */
    fun decode(
        heard: ChordProbabilities,
        beats: DoubleArray,
        downbeats: DoubleArray,
        majorTonic: Int,
        stopIfCancelled: () -> Unit = {},
    ): List<DetailSegment> {
        if (heard.frames == 0) return emptyList()
        // Without beats a steady grid: chords can still change where the network hears it.
        val hasBeats = beats.size >= 2
        val usedBeats = if (hasBeats) beats else doubleArrayOf(0.0, STEADY_BEAT_SECONDS)
        val usedDownbeats = if (hasBeats) downbeats else DoubleArray(0)
        val detail = repeated.share(heard, usedDownbeats, stopIfCancelled)
        val grid = ChordGrid(usedBeats, usedDownbeats, heard.boundary, heard.frames)
        val found = ChordSearch(grid, tables, detail, heard, majorTonic, stopIfCancelled).find().map { withQuality(it, detail) }
        return joinSameSound(joinShortOpenings(found, usedBeats), detail)
    }

    /** The spelling and the quality that the frames favour. */
    private fun withQuality(segment: StateSegment, detail: FloatArray): DetailSegment {
        if (segment.state == NO_CHORD_STATE) return DetailSegment(segment.start, segment.end, NO_CHORD_DETAIL, NO_BASS)
        val family = segment.state / NOTES
        val members = TsumugiVocabulary.MEMBERS[family]
        fun familyAt(frame: Int, root: Int): Float {
            var sum = 0f
            for (quality in members) sum += detail[frame * DETAILS + quality * NOTES + root]
            return sum
        }

        val frames = segment.start until segment.end
        val root = TsumugiVocabulary.equalRoots(family, segment.state % NOTES)
            .maxBy { root -> frames.sumOf { familyAt(it, root).toDouble() } }
        val shares = DoubleArray(members.size)
        for (f in frames) {
            val all = maxOf(familyAt(f, root), LEAST_FAMILY)
            for (i in members.indices) shares[i] += (detail[f * DETAILS + members[i] * NOTES + root] / all).toDouble()
        }
        val quality = members[shares.indices.maxBy { shares[it] }]
        return DetailSegment(segment.start, segment.end, quality * NOTES + root, segment.bass)
    }

    /** A chord that opens with another bass for about a beat and then moves to its root is the plain chord all through. */
    private fun joinShortOpenings(segments: List<DetailSegment>, beats: DoubleArray): List<DetailSegment> {
        fun beatAt(frame: Int) = ChordGrid.beatPosition(beats, frame / ChordGrid.FRAME_RATE)
        val joined = ArrayList<DetailSegment>()
        for (segment in segments) {
            val before = joined.lastOrNull()
            val isOpening = before != null && before.detail == segment.detail && segment.detail != NO_CHORD_DETAIL &&
                joined.getOrNull(joined.size - 2)?.detail != before.detail &&
                segment.bass == segment.root && before.bass != before.root
            if (isOpening && beatAt(before!!.end) - beatAt(before.start) < SHORT_OPENING_BEATS) {
                joined[joined.size - 1] = segment.copy(start = before.start)
            } else {
                joined.add(segment)
            }
        }
        return joined
    }

    /**
     * Two chords in a row over the same bass, with different roots, where one has all the notes of the other: one sound
     * that the network read in two ways. The reading with more probability stays.
     */
    private fun joinSameSound(segments: List<DetailSegment>, detail: FloatArray): List<DetailSegment> {
        val joined = ArrayList<DetailSegment>()
        for (segment in segments) {
            val before = joined.lastOrNull()
            if (before != null && isSameSound(before, segment)) {
                val from = before.start
                val to = segment.end
                val stays = if (weight(before, detail, from, to) >= weight(segment, detail, from, to)) before else segment
                joined[joined.size - 1] = stays.copy(start = from, end = to)
            } else {
                joined.add(segment)
            }
        }
        return joined
    }

    private fun isSameSound(a: DetailSegment, b: DetailSegment): Boolean {
        if (a.detail == NO_CHORD_DETAIL || b.detail == NO_CHORD_DETAIL || a.bass != b.bass || a.root == b.root) return false
        val notesOfA = notes(a)
        val notesOfB = notes(b)
        return notesOfA.containsAll(notesOfB) || notesOfB.containsAll(notesOfA)
    }

    private fun notes(segment: DetailSegment): Set<Int> =
        (0 until NOTES).filter { it == segment.bass || tables.hasTone(segment.quality, segment.root, it) }.toSet()

    private fun weight(segment: DetailSegment, detail: FloatArray, from: Int, to: Int): Double {
        val roots = TsumugiVocabulary.equalRoots(TsumugiVocabulary.FAMILY_OF[segment.quality], segment.root)
        var sum = 0.0
        for (f in from until to) for (root in roots) sum += detail[f * DETAILS + segment.quality * NOTES + root]
        return sum
    }

    private companion object {
        const val STEADY_BEAT_SECONDS = 0.5
        const val SHORT_OPENING_BEATS = 1.25
        const val LEAST_FAMILY = 1e-9f
    }
}
