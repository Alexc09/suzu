package dev.musicplayer.music_player.analysis.chords

import kotlin.math.sqrt

/**
 * How strong each of the 12 notes is over time (librosa's `chroma_cqt` with tuning 0), to hear where the notes change.
 * [push] mono sound at [FastChords.SAMPLE_RATE], then [finish].
 *
 * For a long song, call [rememberChanges] or [rememberBeats] now and then with the times known so far: what the notes do
 * there is kept, and the rows before are freed. The answers are the same as with all rows at the end.
 */
class NoteTable(
    private val hop: Int = HOP,
    /** The most that is kept while no beat says which rows are done with. */
    keptSeconds: Int = KEPT_SECONDS,
) {
    private val table = FrameTable(NOTES)
    private val mostRows = keptSeconds * FastChords.SAMPLE_RATE / hop
    private val cqt = ConstantQ(FastChords.SAMPLE_RATE, hop, OCTAVES, BINS_PER_OCTAVE) { frame, firstBin, values, count ->
        // Each note takes the bin on its pitch and the one on each side.
        for (i in 0 until count) table.add(frame, (firstBin + i + 1) / BINS_PER_NOTE % NOTES, values[i])
    }

    /** The rows before this one are complete and scaled. */
    private var ready = 0

    /** The [change] at each of these times, for rows that may be gone. */
    private val rememberedTimes = DoubleList()
    private val rememberedChanges = DoubleList()

    /** The first of the [changesAt], and the notes between the last beat of them and the one after it. */
    private val beatChanges = DoubleList()
    private var notesAfterLast: DoubleArray? = null

    fun push(sound: FloatArray, count: Int) {
        cqt.push(sound, count)
        scaleUntil(cqt.completeFrames)
        // Without beats nobody says which rows are done with.
        forgetBefore(ready - mostRows)
    }

    fun finish() {
        cqt.finish()
        scaleUntil(cqt.frameCount)
    }

    private fun scaleUntil(end: Int) {
        while (ready < end) {
            val max = (0 until NOTES).maxOf { table.get(ready, it) }
            if (max > 0) for (n in 0 until NOTES) table.set(ready, n, table.get(ready, n) / max)
            ready++
        }
    }

    /**
     * Works out [change] at the first of [times] whose sound is there. [times] rise and begin with those of the call
     * before; later calls may only add times after the last one.
     */
    fun rememberChanges(times: DoubleArray) {
        while (rememberedTimes.size < times.size) {
            val time = times[rememberedTimes.size]
            if (rowAt(time + LOOK) + 2 >= ready) break
            rememberedChanges.add(change(time))
            rememberedTimes.add(time)
        }
        val next = times.getOrNull(rememberedTimes.size) ?: times.lastOrNull() ?: return
        forgetBefore(rowAt(next - LOOK))
    }

    /** The same for [changesAt]: [beats] are the first ones of the song. */
    fun rememberBeats(beats: DoubleArray) = addBeatChanges(beats, isWholeSong = false)

    /** How much the notes differ between just before and just after [seconds] (0 = the same). */
    fun change(seconds: Double): Double {
        if (cqt.frameCount < 2) return 0.0
        val known = rememberedTimes.indexOf(seconds)
        if (known >= 0) return rememberedChanges[known]
        // Only in the middle of minutes without a beat.
        if (frameAt(seconds - LOOK) < table.firstRow) return 0.0
        return difference(mean(seconds - LOOK, seconds - GAP), mean(seconds + GAP, seconds + LOOK))
    }

    /** How much the notes differ between the time from the beat before to each of the [beats], and from it to the next beat. */
    fun changesAt(beats: DoubleArray): DoubleArray {
        addBeatChanges(beats, isWholeSong = true)
        return beatChanges.toArray()
    }

    private fun addBeatChanges(beats: DoubleArray, isWholeSong: Boolean) {
        fun edge(beat: Int) = rowAt(beats[beat]).coerceIn(0, cqt.frameCount)
        while (beatChanges.size < beats.size) {
            val i = beatChanges.size
            val isLast = i == beats.size - 1
            if (isLast && !isWholeSong) break
            val end = if (isLast) cqt.frameCount else edge(i + 1)
            if (end > ready) break
            val before = if (i == 0) middle(0, edge(0)) else notesAfterLast
            val after = middle(edge(i), end)
            beatChanges.add(if (before == null || after == null) 0.0 else difference(before, after))
            notesAfterLast = after
        }
        if (beatChanges.size in 1 until beats.size) forgetBefore(edge(beatChanges.size))
    }

    /** Never rows that are not complete yet: the low notes come seconds after the high ones. */
    private fun forgetBefore(row: Int) = table.forgetBefore(minOf(row, ready))

    /** The middle value (median) of each note in the frames; null when there are none. */
    private fun middle(start: Int, to: Int): DoubleArray? {
        val from = maxOf(start, table.firstRow)
        if (to <= from) return null
        return DoubleArray(NOTES) { note ->
            val values = FloatArray(to - from) { table.get(from + it, note) }.apply { sort() }
            (values[(values.size - 1) / 2].toDouble() + values[values.size / 2]) / 2
        }
    }

    private fun difference(before: DoubleArray, after: DoubleArray): Double {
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
        (seconds * FastChords.SAMPLE_RATE / hop).coerceIn(0.0, cqt.frameCount - 2.0).toInt()

    private fun rowAt(seconds: Double): Int = (seconds * FastChords.SAMPLE_RATE / hop).toInt()

    private fun length(v: DoubleArray) = sqrt(v.sumOf { it * it })

    companion object {
        /** The frame distance that the guess of the downbeats was made with. */
        const val DOWNBEAT_HOP = 1024
        private const val HOP = 512
        private const val NOTES = 12
        private const val OCTAVES = 7
        private const val BINS_PER_NOTE = 3
        private const val BINS_PER_OCTAVE = NOTES * BINS_PER_NOTE

        /** Seconds looked at on each side, and the gap left around the time itself. */
        private const val LOOK = 0.35
        private const val GAP = 0.03

        /** More than two pieces of [SongBeats]. */
        private const val KEPT_SECONDS = 2 * SongBeats.PIECE_SECONDS + 60
    }
}
