package dev.musicplayer.music_player.analysis.chords

import java.io.Closeable
import kotlin.math.abs

/**
 * Finds the beats of a song as it streams in, at the file's own rate. Songs up to [PIECE_SECONDS] are done in
 * one piece, as on the computer. Longer ones (hour-long mixes) are done in pieces that overlap, so the memory
 * stays the same; their key is the one that most of the song has.
 *
 * The samples go straight into the finder's own sound; only the last seconds of a piece are kept here, for the next one.
 * Room for a sound is asked for once: the declared length plus a margin, at most one piece. A long file with a higher rate
 * than [LONG_SONG_RATE] gets shorter pieces instead of a larger sound. [close] it on every way out.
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
) : Closeable {
    private val overlap = sampleRate * OVERLAP_SECONDS
    private val pieceFrames: Int = run {
        val whole = sampleRate.toLong() * pieceSeconds
        val isLong = declaredFrames != null && declaredFrames > whole
        val piece = if (isLong) minOf(whole, LONG_SONG_RATE * pieceSeconds) else whole
        minOf(declaredFrames?.let { it + sampleRate.toLong() * MARGIN_SECONDS } ?: piece, piece).toInt()
    }

    /** The piece being filled; null once the song is finished or closed. */
    private var sound: BeatSound? = openPiece()
    private var pushed = 0
    private var pieceStart = 0L

    /** The last [overlap] samples of a full piece. A song that never comes that far has none. */
    private var tail: FloatArray? = null
    private val beats = ArrayList<Double>()

    /** For each key found, the samples of the pieces that have it. */
    private val keys = LinkedHashMap<String, Long>()

    fun push(samples: FloatArray, count: Int) {
        var from = 0
        while (from < count) {
            if (pushed == pieceFrames) startNextPiece()
            val taken = minOf(count - from, pieceFrames - pushed)
            checkNotNull(sound) { "The song is finished" }.push(samples, from, taken)
            keepTail(samples, from, taken)
            pushed += taken
            from += taken
        }
    }

    private fun openPiece(): BeatSound = finder.openSound(sampleRate, pieceFrames.toLong())

    /** Finds the beats of the full piece; the next one begins with its last seconds. */
    private fun startNextPiece() {
        findPiece()
        val next = openPiece().also { sound = it }
        next.push(checkNotNull(tail), 0, overlap)
        pieceStart += pushed - overlap
        pushed = overlap
        val settledUntil = pieceStart.toDouble() / sampleRate
        onSettled(beats.takeWhile { it < settledUntil }.toDoubleArray())
    }

    /** Copies those of the next [count] samples that are in the piece's last [overlap]. */
    private fun keepTail(samples: FloatArray, from: Int, count: Int) {
        val tailStart = pieceFrames - overlap
        val skipped = maxOf(tailStart - pushed, 0)
        if (skipped >= count) return
        val kept = tail ?: FloatArray(overlap).also { tail = it }
        System.arraycopy(samples, from + skipped, kept, pushed + skipped - tailStart, count - skipped)
    }

    /** The beats of the whole song. Frees the sound. */
    fun finish(): BeatsAndKey {
        if (sound != null) findPiece()
        return BeatsAndKey(beats.toDoubleArray(), keys.maxByOrNull { it.value }?.key)
    }

    /** Frees the sound of a song that was stopped or failed. Can be called again. */
    override fun close() {
        sound?.close()
        sound = null
    }

    private fun findPiece() {
        val found = try {
            checkNotNull(sound) { "The song is finished" }.beats { done -> onProgress(pieceStart + pushed * REPORTED_PART * done) }
        } finally {
            close()
        }
        onProgress((pieceStart + pushed).toDouble())
        if (found == null) return
        // What the piece before had already does not count twice: the song's last seconds are no vote like ten minutes.
        val newSamples = (pushed - if (pieceStart == 0L) 0 else overlap).toLong()
        found.key?.let { keys[it] = (keys[it] ?: 0) + newSamples }
        val offset = pieceStart.toDouble() / sampleRate
        val heard = found.beats.map { it + offset }
        val (until, from) = if (pieceStart == 0L) 0.0 to 0.0 else seam(heard, offset)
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

        /** Bounds the pieces of files with a higher rate. Another value would move the beats of long songs. */
        private const val LONG_SONG_RATE = 48_000L
    }
}
