package dev.musicplayer.music_player.analysis.chords

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.ln1p
import kotlin.math.sin

/**
 * The beats, the guessed first beats of the bars (both in seconds) and the key of a song, and how the detailed network
 * wants to be told about them (Tsumugi's note_chords.py, MIT, LICENCES.md).
 */
class SongRhythm(
    val beats: DoubleArray,
    val downbeats: DoubleArray,
    /** 0 = C … 11 = B; null when not known. */
    val keyPitchClass: Int?,
    val isMinorKey: Boolean,
) {
    /** The key's major tonic, for a minor key its relative major's; 0 when the key is not known. */
    val majorTonic: Int = keyPitchClass?.let { (it + if (isMinorKey) MINOR_TO_MAJOR else 0) % TsumugiVocabulary.NOTES } ?: 0

    /** [frames] rows of [BEAT_FEATURES] from frame [start]: all 0 without beats. */
    fun beatFeatures(start: Int, frames: Int): FloatArray {
        val out = FloatArray(frames * BEAT_FEATURES)
        if (beats.size < 2) return out
        for ((column, marks) in listOf(beats, downbeats).withIndex()) {
            // Only those near the window: an hour has thousands.
            val near = marks.binarySearch(start / ChordGrid.FRAME_RATE - 1).let { if (it < 0) -it - 1 else it }
            for (i in near until marks.size) {
                val mark = marks[i]
                if (mark > (start + frames) / ChordGrid.FRAME_RATE + 1) break
                val frame = floor((mark - start / ChordGrid.FRAME_RATE) * ChordGrid.FRAME_RATE).toInt()
                if (frame in 0 until frames) out[frame * BEAT_FEATURES + column] = 1f
            }
        }
        for (f in 0 until frames) {
            val row = f * BEAT_FEATURES
            val seconds = start / ChordGrid.FRAME_RATE + (f + 0.5) / ChordGrid.FRAME_RATE
            describe(seconds, beats, out, row + 2, row + 6)
            describe(seconds, downbeats, out, row + 4, row + 8)
            out[row + 10] = 1f
        }
        return out
    }

    /** [frames] rows of [KEY_FEATURES]: a 1 for the key (12 major, then 12 minor) and one for "known". */
    fun keyFeatures(frames: Int): FloatArray {
        val out = FloatArray(frames * KEY_FEATURES)
        val key = keyPitchClass?.let { it + if (isMinorKey) TsumugiVocabulary.NOTES else 0 } ?: return out
        for (row in out.indices step KEY_FEATURES) {
            out[row + key] = 1f
            out[row + KEY_FEATURES - 1] = 1f
        }
        return out
    }

    /** Where [seconds] is between two [marks] (sine, cosine), and how long ago the last one was and the next one will be. */
    private fun describe(seconds: Double, marks: DoubleArray, out: FloatArray, phaseAt: Int, distanceAt: Int) {
        val found = marks.binarySearch(seconds)
        val next = if (found >= 0) found + 1 else -found - 1
        val before = marks.getOrNull(next - 1)
        val after = marks.getOrNull(next)
        if (before != null && after != null) {
            val turn = 2 * PI * (seconds - before) / (after - before)
            out[phaseAt] = sin(turn).toFloat()
            out[phaseAt + 1] = cos(turn).toFloat()
        }
        out[distanceAt] = distance(before?.let { seconds - it })
        out[distanceAt + 1] = distance(after?.let { it - seconds })
    }

    private fun distance(seconds: Double?): Float =
        (ln1p((seconds ?: FARTHEST_SECONDS).coerceIn(0.0, FARTHEST_SECONDS)) / ln1p(FARTHEST_SECONDS)).toFloat()

    companion object {
        const val BEAT_FEATURES = 11
        const val KEY_FEATURES = 25
        private const val FARTHEST_SECONDS = 8.0
        private const val MINOR_TO_MAJOR = 3
        private const val BEATS_IN_BAR = 4

        /**
         * Essentia finds no first beats of bars, so they are guessed: every 4th beat, starting with the one of the first
         * four where [notes] change most. [notes] has the hop of [NoteTable.DOWNBEAT_HOP].
         */
        fun guessDownbeats(beats: DoubleArray, notes: NoteTable): DoubleArray {
            if (beats.size < BEATS_IN_BAR) return DoubleArray(0)
            val changes = notes.changesAt(beats)
            val first = (0 until BEATS_IN_BAR).maxBy { offset -> (offset until beats.size step BEATS_IN_BAR).map { changes[it] }.average() }
            return (first until beats.size step BEATS_IN_BAR).map { beats[it] }.toDoubleArray()
        }
    }
}
