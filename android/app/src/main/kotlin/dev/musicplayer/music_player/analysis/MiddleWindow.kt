package dev.musicplayer.music_player.analysis

/**
 * Keeps, as the decoded song streams in, only the samples a [TempoKeyDetector] reads: the whole song,
 * or its middle [maxSeconds] when it is longer (tag.py LONG_S). Keeping only that window bounds the
 * memory of hour-long mixes. [expectedFrames] is the length the file declares. When it is known, the
 * buffer is allocated once at its final size and handed over without a copy: a growing buffer plus a
 * copy needed over twice the window (about 250 MB for 10 minutes at 48 kHz) and ran out of memory.
 * When it is unknown, every sample is kept up to [maxSeconds]; a longer song keeps nothing
 * ([isComplete] false) and the caller decodes it again with the now known length ([receivedFrames]).
 */
class MiddleWindow(sampleRate: Int, expectedFrames: Long?, maxSeconds: Int = TempoKeyDetector.MAX_SECONDS) {
    private val windowFrames = sampleRate.toLong() * maxSeconds
    private val isLengthKnown = expectedFrames != null
    private val start: Long =
        if (expectedFrames != null && expectedFrames > windowFrames) expectedFrames / 2 - windowFrames / 2 else 0L
    private val end: Long =
        if (expectedFrames != null && expectedFrames > windowFrames) start + windowFrames else Long.MAX_VALUE
    private var kept: FloatArrayBuilder? = FloatArrayBuilder(
        if (expectedFrames != null && expectedFrames > 0) minOf(expectedFrames, windowFrames).toInt() else INITIAL_CAPACITY,
    )

    /** Frames pushed so far. */
    var receivedFrames = 0L
        private set

    /** False when the length was unknown and the song turned out longer than the window. */
    val isComplete: Boolean get() = kept != null

    fun push(samples: FloatArray, count: Int) {
        val builder = kept
        if (builder != null) {
            if (!isLengthKnown && receivedFrames + count > windowFrames) {
                kept = null // Too long to keep it all: decode again once the length is known.
            } else {
                val from = maxOf(start - receivedFrames, 0L)
                val to = minOf(end - receivedFrames, count.toLong())
                if (to > from) {
                    val slice = if (from == 0L) samples else samples.copyOfRange(from.toInt(), to.toInt())
                    builder.addAll(slice, (to - from).toInt())
                }
            }
        }
        receivedFrames += count
    }

    /** The kept samples. Call once, after the last [push], and only when [isComplete]. */
    fun samples(): FloatArray = checkNotNull(kept) { "The window was not kept" }.takeArray()

    private companion object {
        /** For a file that does not declare its length. */
        const val INITIAL_CAPACITY = 1 shl 20
    }
}
