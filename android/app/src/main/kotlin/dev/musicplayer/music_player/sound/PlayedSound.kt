package dev.musicplayer.music_player.sound

import java.nio.ByteBuffer

/**
 * What one audio output (an AudioTrack) got, and how far it has played. A seek, a song of another
 * format and the like open a new output, so nothing old can be left in here.
 *
 * In time: a sample is known by its frame number in the output, and the output tells which frame is
 * heard now (Media3 takes that from the AudioTrack's timestamps, about every 10 ms while playing).
 *
 * [onWrite], [onPosition] and the like come from the playback thread, [readHeard] from any other.
 */
class PlayedSound(private val sampleRateHz: Int, private val channelCount: Int, private val nanoTime: () -> Long) {
    /** Hi-res sound is averaged down to at most this rate. */
    private val framesPerSample = (sampleRateHz + HIGHEST_KEPT_RATE_HZ - 1) / HIGHEST_KEPT_RATE_HZ

    val keptRateHz: Int = sampleRateHz / framesPerSample

    /** Null while nobody watches: then there is no memory and no work. */
    @Volatile
    private var ring: Ring? = null

    @Volatile
    private var isPlaying = false

    /** The time at which frame 0 was heard, in [nanoTime]; [UNKNOWN] until the output has told its position. */
    @Volatile
    private var startNanos = UNKNOWN

    /** The player's own volume, as in its fades: it is not in the samples yet. */
    @Volatile
    var volume = 1f

    // The playback thread's. Counted also while nobody watches, or a later start had no place.
    private var writtenFrames = 0L

    /** Any thread. A start keeps the sound from now on. */
    fun setWatched(isWatched: Boolean) {
        ring = if (isWatched) Ring() else null
    }

    fun onPlay() {
        startNanos = UNKNOWN
        isPlaying = true
    }

    fun onPause() {
        isPlaying = false
    }

    fun onPosition(positionUs: Long) {
        if (ring != null) startNanos = nanoTime() - positionUs * NANOS_PER_MICRO
    }

    /** The output took the bytes [from] until [until] of [buffer] (float samples). */
    fun onWrite(buffer: ByteBuffer, from: Int, until: Int) {
        val frames = (until - from) / (channelCount * Float.SIZE_BYTES)
        ring?.add(buffer, from, frames, writtenFrames)
        writtenFrames += frames
    }

    /**
     * Fills [window] with the sound around what is heard [aheadMs] from now, silence where there is
     * none. False when nothing is heard or that part is not kept (watching has just begun).
     */
    fun readHeard(window: DoubleArray, aheadMs: Long): Boolean {
        val ring = ring ?: return false
        val start = startNanos
        if (!isPlaying || start == UNKNOWN) return false
        val heardNanos = nanoTime() - start + aheadMs * NANOS_PER_MILLI
        return ring.read(window, (heardNanos / NANOS_PER_SECOND.toDouble() * sampleRateHz).toLong())
    }

    /** The newest samples, all channels in one. One thread adds, another reads; neither waits. */
    private inner class Ring {
        private val samples = FloatArray(RING_SIZE)
        private var firstFrame = 0L
        private var sum = 0f
        private var framesInSum = 0

        /** Samples added since the start. Written after them, so a reader sees them complete. */
        @Volatile
        private var count = 0L

        fun add(buffer: ByteBuffer, from: Int, frames: Int, frameNumber: Long) {
            var end = count
            if (end == 0L && framesInSum == 0) firstFrame = frameNumber
            val share = 1f / (channelCount * framesPerSample)
            var at = from
            repeat(frames) {
                repeat(channelCount) {
                    sum += buffer.getFloat(at)
                    at += Float.SIZE_BYTES
                }
                if (++framesInSum == framesPerSample) {
                    samples[(end++ and RING_MASK).toInt()] = sum * share
                    sum = 0f
                    framesInSum = 0
                }
            }
            count = end
        }

        fun read(window: DoubleArray, heardFrame: Long): Boolean {
            val end = count
            if (end == 0L || heardFrame < firstFrame) return false
            val first = (heardFrame - firstFrame) / framesPerSample - window.size / 2
            for (i in window.indices) {
                val at = first + i
                window[i] = if (at in 0 until end) samples[(at and RING_MASK).toInt()].toDouble() else 0.0
            }
            // The other half of the ring may be written over at this moment.
            return count - first <= RING_SIZE / 2
        }
    }

    private companion object {
        const val HIGHEST_KEPT_RATE_HZ = 48_000

        /** 2.7 seconds at 48 kHz (512 KB); half of it is more than an output holds (0.75 s). A power of two. */
        const val RING_SIZE = 1 shl 17
        const val RING_MASK = RING_SIZE - 1L

        const val UNKNOWN = Long.MIN_VALUE
        const val NANOS_PER_MICRO = 1000L
        const val NANOS_PER_MILLI = 1_000_000L
        const val NANOS_PER_SECOND = 1_000_000_000L
    }
}
