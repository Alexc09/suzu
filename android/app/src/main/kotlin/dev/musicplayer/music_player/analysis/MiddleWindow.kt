package dev.musicplayer.music_player.analysis

/**
 * Keeps, as the decoded song streams in, only the samples a [TempoKeyDetector] reads: the whole song,
 * or its middle [maxSeconds] when it is longer (tag.py LONG_S). Keeping only that window bounds the
 * memory of hour-long mixes. [expectedFrames] is the length the file declares; when it is unknown,
 * every sample is kept and the detector cuts the window itself.
 */
class MiddleWindow(sampleRate: Int, expectedFrames: Long?, maxSeconds: Int = TempoKeyDetector.MAX_SECONDS) {
    private val windowFrames = sampleRate.toLong() * maxSeconds
    private val start: Long =
        if (expectedFrames != null && expectedFrames > windowFrames) expectedFrames / 2 - windowFrames / 2 else 0L
    private val end: Long =
        if (expectedFrames != null && expectedFrames > windowFrames) start + windowFrames else Long.MAX_VALUE
    private val kept = FloatArrayBuilder(INITIAL_CAPACITY)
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

    fun samples(): FloatArray = kept.toArray()

    private companion object {
        const val INITIAL_CAPACITY = 1 shl 20
    }
}
