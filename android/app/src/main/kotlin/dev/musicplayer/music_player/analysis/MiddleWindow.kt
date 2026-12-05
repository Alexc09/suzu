package dev.musicplayer.music_player.analysis

/**
 * Keeps, as the decoded song streams in, only the samples a [TempoKeyDetector] reads: the whole song,
 * or its middle [maxSeconds] when it is longer (tag.py LONG_S). Keeping only that window bounds the
 * memory of hour-long mixes. [expectedFrames] is the length the file declares; when it is unknown,
 * every sample is kept and the detector cuts the window itself. When it is known, the buffer is
 * allocated once at its final size and handed over without a copy: a growing buffer plus a copy
 * needed over twice the window (about 250 MB for 10 minutes at 48 kHz) and ran out of memory.
 */
class MiddleWindow(sampleRate: Int, expectedFrames: Long?, maxSeconds: Int = TempoKeyDetector.MAX_SECONDS) {
    private val windowFrames = sampleRate.toLong() * maxSeconds
    private val start: Long =
        if (expectedFrames != null && expectedFrames > windowFrames) expectedFrames / 2 - windowFrames / 2 else 0L
    private val end: Long =
        if (expectedFrames != null && expectedFrames > windowFrames) start + windowFrames else Long.MAX_VALUE
    private val kept = FloatArrayBuilder(
        if (expectedFrames != null && expectedFrames > 0) minOf(expectedFrames, windowFrames).toInt() else INITIAL_CAPACITY,
    )
    private var received = 0L

    fun push(samples: FloatArray, count: Int) {
        val from = maxOf(start - received, 0L)
        val to = minOf(end - received, count.toLong())
        if (to > from) {
            val slice = if (from == 0L) samples else samples.copyOfRange(from.toInt(), to.toInt())
            kept.addAll(slice, (to - from).toInt())
        }
        received += count
    }

    /** The kept samples. Call once, after the last [push]. */
    fun samples(): FloatArray = kept.takeArray()

    private companion object {
        /** For a file that does not declare its length. */
        const val INITIAL_CAPACITY = 1 shl 20
    }
}
