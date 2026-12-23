package dev.musicplayer.music_player.analysis

/**
 * Keeps, as the decoded song streams in, only the samples a [TempoKeyDetector] reads: the whole song,
 * or its middle [maxSeconds] when it is longer (tag.py LONG_S). Keeping only that window bounds the
 * memory of hour-long mixes. [expectedFrames] is the length the file declares.
 *
 * The buffer is allocated once and never grows or is copied: the detector gets it with the
 * [keptFrames] count. A growing buffer doubled on the phone for m4a songs, whose AAC decoder sends a
 * few thousand frames more than the file declares (a 182 MB array beside the 91 MB one for a
 * 9.5-minute song), and a trimming copy needs twice the window too.
 *
 * A song declared longer than the window keeps exactly its middle window. One that ends before that
 * window does was declared far too long ([isComplete] false): an MP3 of changing bitrate without a
 * length header that starts with silence is measured by the silence's 32 kbps. Otherwise the buffer holds
 * the declared length plus [OVERRUN_SECONDS] (MP3 lengths are estimates, AAC adds padding), capped
 * at the window, or the whole window when the length is unknown. A song that turns out longer than
 * that keeps nothing ([isComplete] false), so a wrong length never makes it hold more, and the caller
 * decodes it again with the now known length ([receivedFrames]).
 */
class MiddleWindow(sampleRate: Int, expectedFrames: Long?, maxSeconds: Int = TempoKeyDetector.MAX_SECONDS) {
    private val windowFrames = sampleRate.toLong() * maxSeconds
    private val isDeclaredLonger = expectedFrames != null && expectedFrames > windowFrames
    private val start: Long = if (isDeclaredLonger) expectedFrames!! / 2 - windowFrames / 2 else 0L
    private val end: Long = if (isDeclaredLonger) start + windowFrames else Long.MAX_VALUE
    private val endToleranceFrames = sampleRate.toLong() * END_TOLERANCE_SECONDS
    private val capacity: Int = when {
        isDeclaredLonger -> windowFrames
        expectedFrames != null -> minOf(maxOf(expectedFrames, 0L) + sampleRate.toLong() * OVERRUN_SECONDS, windowFrames)
        else -> windowFrames
    }.toInt()
    private var kept: FloatArray? = FloatArray(capacity)

    /** Samples kept so far, from the start of [samples]. */
    var keptFrames = 0
        private set

    /** Frames pushed so far. */
    var receivedFrames = 0L
        private set

    /**
     * False when the song, once all of it is [push]ed, turned out longer than the buffer (its length
     * unknown or declared shorter), or so much shorter than declared that it ended before the window.
     */
    val isComplete: Boolean
        get() = kept != null && (!isDeclaredLonger || receivedFrames >= end - endToleranceFrames)

    /** Frees the buffer of a window that is not complete, so the next one is not held beside it. */
    fun release() {
        kept = null
    }

    fun push(samples: FloatArray, count: Int) {
        val buffer = kept
        if (buffer != null) {
            if (end == Long.MAX_VALUE && receivedFrames + count > capacity) {
                kept = null // Longer than the buffer: decode again once the length is known.
            } else {
                val from = maxOf(start - receivedFrames, 0L)
                val to = minOf(end - receivedFrames, count.toLong())
                if (to > from) {
                    val length = (to - from).toInt()
                    System.arraycopy(samples, from.toInt(), buffer, keptFrames, length)
                    keptFrames += length
                }
            }
        }
        receivedFrames += count
    }

    /**
     * The buffer, without a copy: only its first [keptFrames] samples are the song's. Call after the
     * last [push], and only when [isComplete].
     */
    fun samples(): FloatArray = checkNotNull(kept) { "The window was not kept" }

    companion object {
        /** How much longer than declared a song may turn out and still be kept in one decode. */
        const val OVERRUN_SECONDS = 60

        /** How much of the window's end may be missing: too little to decode the song again. */
        private const val END_TOLERANCE_SECONDS = 1
    }
}
