package dev.musicplayer.music_player.analysis.chords

import kotlin.math.abs

/**
 * Finds the beats of a song as it streams in, at the file's own rate. Songs up to [PIECE_SECONDS] are done in
 * one piece, as on the computer. Longer ones (hour-long mixes) are done in pieces that overlap, so the memory
 * stays the same; their key is the one that most of the song has.
 *
 * The buffer is allocated once: the declared length plus a margin, at most one piece. A long file with a higher rate than
 * [LONG_SONG_RATE] gets shorter pieces instead of a larger buffer.
 */
class SongBeats(
    private val finder: BeatFinder,
    private val sampleRate: Int,
    declaredFrames: Long?,
    private val pieceSeconds: Int = PIECE_SECONDS,
    /** Gets, after each piece but the last, the song's beats until now that no later piece changes. */
    private val onSettled: (DoubleArray) -> Unit = {},
    /** Gets the frames done so far; returns false to stop. */
    private val onProgress: (Double) -> Boolean,
) {
    private val overlap = sampleRate * OVERLAP_SECONDS
    private var buffer: FloatArray? = run {
        val whole = sampleRate.toLong() * pieceSeconds
        val isLong = declaredFrames != null && declaredFrames > whole
        val piece = if (isLong) minOf(whole, LONG_SONG_RATE * pieceSeconds) else whole
        FloatArray(minOf(declaredFrames?.let { it + sampleRate.toLong() * MARGIN_SECONDS } ?: piece, piece).toInt())
    }
    private var buffered = 0
    private var bufferStart = 0L
    private val beats = ArrayList<Double>()

    /** For each key found, the samples of the pieces that have it. */
    private val keys = LinkedHashMap<String, Long>()

    fun push(samples: FloatArray, count: Int) {
        val into = checkNotNull(buffer) { "The song is finished" }
        var from = 0
        while (from < count) {
            if (buffered == into.size) {
                findPiece(into)
                System.arraycopy(into, buffered - overlap, into, 0, overlap)
                bufferStart += buffered - overlap
                buffered = overlap
                val settledUntil = bufferStart.toDouble() / sampleRate
                onSettled(beats.takeWhile { it < settledUntil }.toDoubleArray())
            }
            val taken = minOf(count - from, into.size - buffered)
            System.arraycopy(samples, from, into, buffered, taken)
            buffered += taken
            from += taken
        }
    }

    /** The beats of the whole song. Frees the sound. */
    fun finish(): BeatsAndKey {
        buffer?.let { findPiece(it) }
        buffer = null
        return BeatsAndKey(beats.toDoubleArray(), keys.maxByOrNull { it.value }?.key)
    }

    private fun findPiece(samples: FloatArray) {
        val found = finder.find(samples, buffered, sampleRate) { done ->
            onProgress(bufferStart + buffered * REPORTED_PART * done)
        }
        onProgress((bufferStart + buffered).toDouble())
        if (found == null) return
        // What the piece before had already does not count twice: the song's last seconds are no vote like ten minutes.
        val newSamples = (buffered - if (bufferStart == 0L) 0 else overlap).toLong()
        found.key?.let { keys[it] = (keys[it] ?: 0) + newSamples }
        val offset = bufferStart.toDouble() / sampleRate
        val heard = found.beats.map { it + offset }
        val (until, from) = if (bufferStart == 0L) 0.0 to 0.0 else seam(heard, offset)
        beats.removeAll { it >= until }
        for (time in heard) if (time >= from && time - (beats.lastOrNull() ?: -1.0) > MIN_BEAT_SECONDS) beats.add(time)
    }

    /**
     * Where the beats of the piece before end, and where those of the piece from [offset] on begin: at the beat nearest to
     * the middle of the overlap that both have, so none is lost or there twice. In the middle when they have none.
     */
    private fun seam(heard: List<Double>, offset: Double): Pair<Double, Double> {
        val middle = offset + OVERLAP_SECONDS / 2.0
        return beats.asReversed().asSequence().takeWhile { it >= offset }
            .mapNotNull { old -> heard.minByOrNull { abs(it - old) }?.takeIf { abs(it - old) <= SAME_BEAT_SECONDS }?.let { old to it } }
            .minByOrNull { (old, _) -> abs(old - middle) } ?: (middle to middle)
    }

    companion object {
        const val PIECE_SECONDS = 600
        private const val OVERLAP_SECONDS = 10
        private const val MARGIN_SECONDS = 60

        /** The part of the beat tracking that reports progress (the rest is one long step). */
        private const val REPORTED_PART = 0.3

        /** Shorter than any beat that Essentia finds (208 a minute), for the seam between two pieces. */
        private const val MIN_BEAT_SECONDS = 0.2

        /** Two pieces hear one beat at times this near to each other. */
        private const val SAME_BEAT_SECONDS = 0.07

        /** 10 minutes at this rate are 115 MB. */
        private const val LONG_SONG_RATE = 48_000L
    }
}
