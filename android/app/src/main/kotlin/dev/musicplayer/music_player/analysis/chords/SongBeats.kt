package dev.musicplayer.music_player.analysis.chords

/**
 * Finds the beats of a song as it streams in, at the file's own rate. Songs up to [PIECE_SECONDS] are done in
 * one piece, as on the computer. Longer ones (hour-long mixes) are done in pieces that overlap, so the memory
 * stays the same; their key is the one that most pieces have.
 *
 * The buffer is allocated once: the declared length plus a margin, at most one piece.
 */
class SongBeats(
    private val finder: BeatFinder,
    private val sampleRate: Int,
    declaredFrames: Long?,
    private val pieceSeconds: Int = PIECE_SECONDS,
    /** Gets the frames done so far; returns false to stop. */
    private val onProgress: (Double) -> Boolean,
) {
    private val overlap = sampleRate * OVERLAP_SECONDS
    private var buffer: FloatArray? = run {
        val piece = sampleRate.toLong() * pieceSeconds
        FloatArray(minOf(declaredFrames?.let { it + sampleRate.toLong() * MARGIN_SECONDS } ?: piece, piece).toInt())
    }
    private var buffered = 0
    private var bufferStart = 0L
    private val beats = ArrayList<Double>()
    private val keys = HashMap<String, Int>()

    fun push(samples: FloatArray, count: Int) {
        val into = checkNotNull(buffer) { "The song is finished" }
        var from = 0
        while (from < count) {
            if (buffered == into.size) {
                findPiece(into)
                System.arraycopy(into, buffered - overlap, into, 0, overlap)
                bufferStart += buffered - overlap
                buffered = overlap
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
        found.key?.let { keys[it] = (keys[it] ?: 0) + 1 }
        val offset = bufferStart.toDouble() / sampleRate
        // Two pieces meet in the middle of their overlap.
        val from = if (bufferStart == 0L) 0.0 else offset + OVERLAP_SECONDS / 2.0
        beats.removeAll { it >= from }
        for (beat in found.beats) {
            val time = beat + offset
            if (time >= from && time - (beats.lastOrNull() ?: -1.0) > MIN_BEAT_SECONDS) beats.add(time)
        }
    }

    companion object {
        const val PIECE_SECONDS = 600
        private const val OVERLAP_SECONDS = 10
        private const val MARGIN_SECONDS = 60

        /** The part of the beat tracking that reports progress (the rest is one long step). */
        private const val REPORTED_PART = 0.3

        /** Shorter than any beat that Essentia finds (208 a minute), for the seam between two pieces. */
        private const val MIN_BEAT_SECONDS = 0.2
    }
}
