package dev.musicplayer.music_player.analysis

import java.io.Closeable

/**
 * Passes on, as the decoded song streams in, only the samples a [TempoKeyDetector] reads: the whole song,
 * or its middle [maxSeconds] when it is longer (tag.py LONG_S). Only that window bounds the
 * memory of hour-long mixes. [expectedFrames] is the length the file declares.
 *
 * The samples go straight into the detector's own sound ([openSound] gets the frames to make room for), so nothing
 * here grows with the song. The room is asked for once and is never too small: a growing buffer doubled on the phone
 * for m4a songs, whose AAC decoder sends a few thousand frames more than the file declares.
 *
 * A song declared longer than the window keeps exactly its middle window. One that ends before that
 * window does was declared far too long ([isComplete] false): an MP3 of changing bitrate without a
 * length header that starts with silence is measured by the silence's 32 kbps. Otherwise there is room for
 * the declared length plus [OVERRUN_SECONDS] (MP3 lengths are estimates, AAC adds padding), capped
 * at the window, or the whole window when the length is unknown. A song that turns out longer than
 * that keeps nothing ([isComplete] false), so a wrong length never makes it hold more, and the caller
 * decodes it again with the now known length ([receivedFrames]).
 *
 * A sound that can't be opened or filled (no memory) does not stop the decoder: [detect] throws the error.
 */
class MiddleWindow(
    sampleRate: Int,
    expectedFrames: Long?,
    maxSeconds: Int = TempoKeyDetector.MAX_SECONDS,
    openSound: (frames: Long) -> TempoKeySound,
) : Closeable {
    private val windowFrames = sampleRate.toLong() * maxSeconds
    private val isDeclaredLonger = expectedFrames != null && expectedFrames > windowFrames
    private val start: Long = if (isDeclaredLonger) expectedFrames!! / 2 - windowFrames / 2 else 0L
    private val end: Long = if (isDeclaredLonger) start + windowFrames else Long.MAX_VALUE
    private val endToleranceFrames = sampleRate.toLong() * END_TOLERANCE_SECONDS
    private val capacity: Long = when {
        isDeclaredLonger -> windowFrames
        expectedFrames != null -> minOf(maxOf(expectedFrames, 0L) + sampleRate.toLong() * OVERRUN_SECONDS, windowFrames)
        else -> windowFrames
    }
    private var failure: Throwable? = null

    /** Null when the song turned out longer than the room for it, or after a [failure]. */
    private var sound: TempoKeySound? = noteFailure { openSound(capacity) }

    /** Frames pushed so far. */
    var receivedFrames = 0L
        private set

    /**
     * False when the song, once all of it is [push]ed, turned out longer than the room for it (its length
     * unknown or declared shorter), or so much shorter than declared that it ended before the window. True after an
     * error, which another decode would not repair.
     */
    val isComplete: Boolean
        get() = failure != null || (sound != null && (!isDeclaredLonger || receivedFrames >= end - endToleranceFrames))

    fun push(samples: FloatArray, count: Int) {
        val into = sound
        if (into != null) {
            if (end == Long.MAX_VALUE && receivedFrames + count > capacity) {
                into.close() // Too long: decode again once the length is known.
                sound = null
            } else {
                val from = maxOf(start - receivedFrames, 0L)
                val to = minOf(end - receivedFrames, count.toLong())
                if (to > from && noteFailure { into.push(samples, from.toInt(), (to - from).toInt()) } == null) {
                    into.close()
                    sound = null
                }
            }
        }
        receivedFrames += count
    }

    /** BPM and key of the window. Call after the last [push], and only when [isComplete]. */
    fun detect(): TempoKey? {
        failure?.let { throw it }
        return checkNotNull(sound) { "The window was not kept" }.detect()
    }

    /** Frees the sound. Can be called again, and while another thread is in [detect]: it then waits for it. */
    override fun close() {
        sound?.close()
    }

    /** The errors that cost only BPM and key, as in [SongAnalyser]; null after one. */
    private fun <T : Any> noteFailure(work: () -> T): T? = try {
        work()
    } catch (e: RuntimeException) {
        failure = e
        null
    } catch (e: OutOfMemoryError) {
        failure = e
        null
    }

    companion object {
        /** How much longer than declared a song may turn out and still be kept in one decode. */
        const val OVERRUN_SECONDS = 60

        /** How much of the window's end may be missing: too little to decode the song again. */
        private const val END_TOLERANCE_SECONDS = 1
    }
}
