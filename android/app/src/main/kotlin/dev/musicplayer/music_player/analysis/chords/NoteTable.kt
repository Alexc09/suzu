package dev.musicplayer.music_player.analysis.chords

import kotlin.math.sqrt

/**
 * How strong each of the 12 notes is over time (librosa's `chroma_cqt` with tuning 0), to hear where the notes change.
 * [push] mono sound at [FastChords.SAMPLE_RATE], then [finish].
 */
class NoteTable {
    private val table = FrameTable(NOTES)
    private val cqt = ConstantQ(FastChords.SAMPLE_RATE, HOP, OCTAVES, BINS_PER_OCTAVE) { frame, firstBin, values, count ->
        // Each note takes the bin on its pitch and the one on each side.
        for (i in 0 until count) table.add(frame, (firstBin + i + 1) / BINS_PER_NOTE % NOTES, values[i])
    }

    fun push(sound: FloatArray, count: Int) = cqt.push(sound, count)

    fun finish() {
        cqt.finish()
        for (f in 0 until cqt.frameCount) {
            val max = (0 until NOTES).maxOf { table.get(f, it) }
            if (max > 0) for (n in 0 until NOTES) table.set(f, n, table.get(f, n) / max)
        }
    }

    /** How much the notes differ between just before and just after [seconds] (0 = the same). */
    fun change(seconds: Double): Double {
        if (cqt.frameCount < 2) return 0.0
        val before = mean(seconds - LOOK, seconds - GAP)
        val after = mean(seconds + GAP, seconds + LOOK)
        var dot = 0.0
        for (n in 0 until NOTES) dot += before[n] * after[n]
        return 1 - dot / (length(before) * length(after) + 1e-9)
    }

    private fun mean(from: Double, to: Double): DoubleArray {
        val first = frameAt(from)
        val last = frameAt(to)
        return DoubleArray(NOTES) { n -> (first..last).sumOf { table.get(it, n).toDouble() } / (last - first + 1) }
    }

    private fun frameAt(seconds: Double): Int =
        (seconds * FastChords.SAMPLE_RATE / HOP).coerceIn(0.0, cqt.frameCount - 2.0).toInt()

    private fun length(v: DoubleArray) = sqrt(v.sumOf { it * it })

    private companion object {
        const val NOTES = 12
        const val OCTAVES = 7
        const val BINS_PER_NOTE = 3
        const val BINS_PER_OCTAVE = NOTES * BINS_PER_NOTE
        const val HOP = 512

        /** Seconds looked at on each side, and the gap left around the time itself. */
        const val LOOK = 0.35
        const val GAP = 0.03
    }
}
