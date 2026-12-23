package dev.musicplayer.music_player.analysis.chords

import kotlin.math.abs

/** Tsumugi's network: one window of stereo sound (all left samples, then all right ones) with its beats and key. */
fun interface DetailedNetwork {
    /** Writes the window's [DetailedChords.WINDOW_FRAMES] rows into [into]. */
    fun listen(sound: FloatArray, beats: FloatArray, keys: FloatArray, into: ChordProbabilities)
}

/**
 * The "Detailed" chords: Tsumugi's network (MIT, LICENCES.md) over windows of 10 s, of which the middle 6.7 s are used,
 * then its decoder. The decoder gets songs up to [pieceFrames] in one piece; longer ones in pieces that overlap, so the
 * memory stays the same.
 *
 * Push the song's stereo sound at [SAMPLE_RATE], then call [finish]. It can be stopped between two windows and goes on
 * later: after [restart], push the sound from the song's start again; windows that are done are skipped.
 */
class DetailedChords(
    private val rhythm: SongRhythm,
    private val decoder: TsumugiDecoder,
    totalSamples: Long,
    private val pieceFrames: Int = PIECE_FRAMES,
) {
    private val songFrames = (totalSamples / SAMPLES_PER_FRAME).toInt()
    private val windows = (songFrames + USED_FRAMES - 1) / USED_FRAMES
    private var window = 0

    private val heard = ChordProbabilities(WINDOW_FRAMES)
    private val piece = ChordProbabilities(minOf(songFrames, pieceFrames))
    private var pieceStart = 0
    private var pieceFilled = 0
    private val overlap = minOf(OVERLAP_FRAMES, piece.frames / 2)

    /** The rows of the window's result that are already in the piece. */
    private var kept = 0
    private val found = ArrayList<DetailSegment>()

    private val left = Channel()
    private val right = Channel()

    /** The part of the windows that is done. */
    val done: Double get() = if (windows == 0) 1.0 else window.toDouble() / windows

    fun restart() {
        left.restart()
        right.restart()
    }

    fun pushLeft(samples: FloatArray, count: Int) = left.push(samples, count)

    fun pushRight(samples: FloatArray, count: Int) = right.push(samples, count)

    /** Runs the windows whose sound is there. Call it after each push to both sides. [onWindow] may throw to stop. */
    fun run(network: DetailedNetwork, onWindow: () -> Unit) {
        while (window < windows && minOf(left.end, right.end) >= windowStart() + WINDOW_SAMPLES) runWindow(network, onWindow)
    }

    /** The chords of the whole song, up to its end at [songMs]. */
    fun finish(network: DetailedNetwork, songMs: Long, onWindow: () -> Unit): List<SongChord> {
        // A song shorter than a window is filled up with silence.
        while (window < windows) runWindow(network, onWindow)
        if (songFrames > 0) addPiece(decodePiece(onWindow))
        return found.mapIndexed { i, segment ->
            val end = if (i == found.size - 1) songMs else millis(segment.end)
            if (segment.detail == TsumugiVocabulary.NO_CHORD_DETAIL) {
                SongChord(millis(segment.start), end, null, "")
            } else {
                val quality = TsumugiVocabulary.QUALITIES[segment.quality]
                SongChord(millis(segment.start), end, segment.root, quality, segment.bass.takeIf { it != segment.root })
            }
        }
    }

    private fun windowStartFrame(): Int = minOf(maxOf(0, window * USED_FRAMES - MARGIN_FRAMES), maxOf(0, songFrames - WINDOW_FRAMES))

    private fun windowStart(): Long = windowStartFrame().toLong() * SAMPLES_PER_FRAME

    private fun runWindow(network: DetailedNetwork, onWindow: () -> Unit) {
        val start = windowStartFrame()
        val sound = FloatArray(2 * WINDOW_SAMPLES)
        left.copyTo(sound, 0)
        right.copyTo(sound, WINDOW_SAMPLES)
        network.listen(sound, rhythm.beatFeatures(start, WINDOW_FRAMES), rhythm.keyFeatures(WINDOW_FRAMES), heard)
        val used = window * USED_FRAMES
        keep(used - start, minOf(USED_FRAMES, songFrames - used), onWindow)
        window++
        left.forget(windowStart())
        right.forget(windowStart())
        onWindow()
    }

    /** Adds [count] rows of [heard] to the piece; a full piece is decoded first. */
    private fun keep(from: Int, count: Int, stopIfCancelled: () -> Unit) {
        // When it is stopped here, the window runs again later, and the rows that are in the piece are not added twice.
        while (kept < count) {
            if (pieceFilled == piece.frames) {
                addPiece(decodePiece(stopIfCancelled))
                piece.copyFrom(piece, pieceFilled - overlap, 0, overlap)
                pieceStart += pieceFilled - overlap
                pieceFilled = overlap
            }
            val taken = minOf(count - kept, piece.frames - pieceFilled)
            piece.copyFrom(heard, from + kept, pieceFilled, taken)
            kept += taken
            pieceFilled += taken
        }
        kept = 0
    }

    private fun decodePiece(stopIfCancelled: () -> Unit): List<DetailSegment> {
        val frames = pieceFilled
        val from = pieceStart / ChordGrid.FRAME_RATE
        val to = (pieceStart + frames) / ChordGrid.FRAME_RATE
        // Songs in one piece keep every beat, as Tsumugi does.
        fun inPiece(times: DoubleArray) =
            if (frames == songFrames) times else times.filter { it >= from && it < to }.map { it - from }.toDoubleArray()
        return decoder.decode(piece.first(frames), inPiece(rhythm.beats), inPiece(rhythm.downbeats), rhythm.majorTonic, stopIfCancelled)
    }

    /**
     * Two pieces meet at the chord change nearest to the middle of their overlap that both have, so that no chord is cut
     * where nothing changes. In the middle when they have none.
     */
    private fun addPiece(chords: List<DetailSegment>) {
        val cut = if (pieceStart == 0) 0 else seam(chords)
        while (found.isNotEmpty() && found.last().start >= cut) found.removeAt(found.size - 1)
        if (found.isNotEmpty()) found[found.size - 1] = found.last().copy(end = cut)
        for (chord in chords) {
            val end = chord.end + pieceStart
            if (end <= cut) continue
            val start = maxOf(chord.start + pieceStart, cut)
            val before = found.lastOrNull()
            if (before != null && before.detail == chord.detail && before.bass == chord.bass) {
                found[found.size - 1] = before.copy(end = end)
            } else {
                found.add(chord.copy(start = start, end = end))
            }
        }
    }

    private fun seam(chords: List<DetailSegment>): Int {
        val middle = pieceStart + overlap / 2
        val changes = chords.drop(1).mapTo(HashSet()) { it.start + pieceStart }
        return found.map { it.start }.filter { it > pieceStart && it < pieceStart + overlap && it in changes }
            .minByOrNull { abs(it - middle) } ?: middle
    }

    /** One side's sound from the next window's start on. */
    private class Channel {
        private var samples = FloatArray(WINDOW_SAMPLES + SPARE_SAMPLES)
        private var start = 0L
        private var count = 0

        /** The samples already seen, and where the next window starts. */
        private var received = 0L
        private var needed = 0L
        val end: Long get() = received

        fun restart() {
            received = 0
            start = needed
            count = 0
        }

        fun push(from: FloatArray, size: Int) {
            val skipped = (needed - received).coerceIn(0, size.toLong()).toInt()
            val taken = size - skipped
            if (count + taken > samples.size) samples = samples.copyOf(count + taken + SPARE_SAMPLES)
            System.arraycopy(from, skipped, samples, count, taken)
            count += taken
            received += size
        }

        fun copyTo(sound: FloatArray, at: Int) = System.arraycopy(samples, 0, sound, at, minOf(count, WINDOW_SAMPLES))

        /** Drops what lies before [sample]. */
        fun forget(sample: Long) {
            val dropped = minOf(sample - start, count.toLong()).toInt()
            System.arraycopy(samples, dropped, samples, 0, count - dropped)
            count -= dropped
            start = sample
            needed = sample
        }
    }

    companion object {
        const val SAMPLE_RATE = 25_600
        const val SAMPLES_PER_FRAME = 1024
        const val WINDOW_FRAMES = 250
        const val WINDOW_SAMPLES = WINDOW_FRAMES * SAMPLES_PER_FRAME

        /** The network knows least about the edges of a window: a sixth on each side is left out. */
        private const val MARGIN_FRAMES = 41
        const val USED_FRAMES = WINDOW_FRAMES - 2 * MARGIN_FRAMES

        /** 10 minutes, and half a minute that two pieces share. */
        const val PIECE_FRAMES = 15_000
        private const val OVERLAP_FRAMES = 750
        private const val SPARE_SAMPLES = 16_384

        private fun millis(frame: Int): Long = Math.round(frame * 1000 / ChordGrid.FRAME_RATE)
    }
}
