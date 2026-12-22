package dev.musicplayer.music_player.analysis

import android.os.Process
import java.util.ArrayDeque
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.TimeUnit

/** Decodes a song from a time on: the seam between [SideBySideReader] and the platform decoder. */
internal fun interface SectionSource {
    /** Gives each chunk to [onChunk] until the song ends or it returns false; throws when [isStopped]. */
    fun read(fromUs: Long, isStopped: () -> Boolean, onChunk: (DecodedChunk) -> Boolean)
}

/**
 * Reads a song in short sections with several decoders at once, and hands their chunks on in song
 * order. Android passes every packet to a decoder in another process and back, and one decoder
 * alone mostly waits for that.
 *
 * Each decoder starts [SETTLE_US] before its section and goes on [JOIN_US] into the next one, so two
 * decoders make the chunks of that stretch. The next section follows only when these have the same
 * times and the same samples, bit for bit. So no sample is left out or doubled at a join, a decoder
 * that has not settled is noticed, and the encoder's delay and padding are treated as in one read.
 * Silence is the same wherever a decoder is, so the stretch goes on until its sound changes, for at
 * most [LONGEST_JOIN_US].
 *
 * One difference can stay unnoticed: noise that an AAC encoder left for the decoder to make up
 * depends on where the decoder started. Between the joins it can differ very slightly from one read.
 *
 * Memory is bounded: at most [decoders] + 2 sections are held, and a section holds a limited number
 * of samples, whatever times a broken file gives them. A file whose times stand still or go back, or
 * whose sample rate or channels change, is not read this way. Nor is one that can't jump: each
 * section would be decoded from the song's start.
 */
internal class SideBySideReader(
    private val source: SectionSource,
    private val decoders: Int,
    private val sectionUs: Long,
) {
    private class Kept(val timeUs: Long, val samples: FloatArray, val frames: Int, val channels: Int, val sampleRate: Int) {
        fun isSameAs(other: Kept) = timeUs == other.timeUs && frames == other.frames && channels == other.channels &&
            sampleRate == other.sampleRate && samples.contentEquals(other.samples)

        /** Whether a sample changes, so that sound given one chunk too late is noticed. */
        fun soundsUnlike(other: Kept) = (0 until minOf(samples.size, other.samples.size)).any { samples[it] != other.samples[it] }

        fun asChunk() = DecodedChunk(timeUs, samples, frames, channels, sampleRate)
    }

    /** A section's own chunks, and those after its end ([join]) that the next section must begin with. */
    private class Section(val chunks: List<Kept>, val join: List<Kept>, val reachesSongEnd: Boolean) {
        fun beginsWith(expected: List<Kept>): Boolean {
            val begin = chunks + join
            return expected.isNotEmpty() && begin.size >= expected.size && expected.indices.all { expected[it].isSameAs(begin[it]) }
        }
    }

    /**
     * Gives the chunks of a song of [durationUs] to [onChunk] on this thread. Returns true when that
     * was the whole song. False: a section failed or did not join ([onProblem] says which); the
     * chunks given so far stand, and the caller reads the rest itself. What [onChunk] throws comes
     * through as itself.
     */
    fun read(durationUs: Long, onProblem: (String) -> Unit, onChunk: (DecodedChunk) -> Unit): Boolean {
        val count = (durationUs / sectionUs).toInt().coerceAtLeast(1) // the last one is up to twice as long
        val priority = Process.getThreadPriority(Process.myTid())
        val pool = Executors.newFixedThreadPool(decoders) { work ->
            val atSamePriority = Runnable {
                Process.setThreadPriority(priority) // the job runs in the background, so its readers do too
                work.run()
            }
            Thread(atSamePriority, THREAD_NAME)
        }
        val waiting = ArrayDeque<Future<Section>>()
        var submitted = 0
        fun submitMore() {
            while (submitted < count && waiting.size <= decoders) {
                val index = submitted++
                waiting += pool.submit<Section> { readSection(index, isLast = index == count - 1) }
            }
        }
        try {
            submitMore()
            var expected: List<Kept>? = null
            for (index in 0 until count) {
                val section = try {
                    waiting.remove().get()
                } catch (e: ExecutionException) {
                    onProblem("Section ${index + 1} of $count failed: ${e.cause}")
                    return false
                }
                if (expected?.let(section::beginsWith) == false) {
                    onProblem("Section ${index + 1} of $count does not join the one before")
                    return false
                }
                submitMore()
                section.chunks.forEach { onChunk(it.asChunk()) }
                if (section.reachesSongEnd) {
                    section.join.forEach { onChunk(it.asChunk()) }
                    return true
                }
                expected = section.join
            }
            error("The last section goes on to the song's end")
        } finally {
            pool.shutdownNow()
            // The next song must not start while these decoders are still open.
            pool.awaitTermination(CLOSE_WAIT_SECONDS, TimeUnit.SECONDS)
        }
    }

    private fun readSection(index: Int, isLast: Boolean): Section {
        val startUs = index * sectionUs
        val endUs = if (isLast) Long.MAX_VALUE else startUs + sectionUs
        val mostSamples = if (isLast) 2 * MOST_SAMPLES else MOST_SAMPLES
        val chunks = ArrayList<Kept>()
        val join = ArrayList<Kept>()
        var joinHasSound = false
        var reachesSongEnd = true
        val thread = Thread.currentThread()
        var samplesKept = 0L
        var lastUs = Long.MIN_VALUE
        var sampleRate = 0
        var channels = 0
        val fromUs = (startUs - SETTLE_US).coerceAtLeast(0)
        source.read(fromUs, thread::isInterrupted) { chunk ->
            val isFirstChunk = sampleRate == 0
            if (isFirstChunk && chunk.timeUs < fromUs - sectionUs) throw AudioDecodeException("The jump landed far too early")
            // The packets inside an Opus song's pre-skip all have the start's time.
            if (chunk.timeUs <= lastUs && chunk.timeUs > START_US) throw AudioDecodeException("The song's times do not go forward")
            lastUs = chunk.timeUs
            // Compared with the decoder's first chunk: an HE-AAC file can declare half the rate that it decodes to.
            if (isFirstChunk) {
                sampleRate = chunk.sampleRate
                channels = chunk.channels
            } else if (chunk.sampleRate != sampleRate || chunk.channels != channels) {
                throw AudioDecodeException("The song's sample rate or channels change")
            }
            val isInJoin = join.isNotEmpty() || chunk.timeUs >= endUs
            if (isInJoin && joinHasSound && chunk.timeUs >= endUs + JOIN_US) {
                reachesSongEnd = false
                return@read false
            }
            if (isInJoin && chunk.timeUs >= endUs + LONGEST_JOIN_US) throw AudioDecodeException("Its end is silent for too long to check the join")
            if (isInJoin || index == 0 || chunks.isNotEmpty() || chunk.timeUs >= startUs) {
                samplesKept += chunk.frames.toLong() * chunk.channels
                if (samplesKept > mostSamples) throw AudioDecodeException("A section is longer than the song says")
                val kept = with(chunk) { Kept(timeUs, samples.copyOf(frames * this.channels), frames, this.channels, this.sampleRate) }
                if (isInJoin) {
                    joinHasSound = joinHasSound || join.lastOrNull()?.soundsUnlike(kept) == true
                    join += kept
                } else {
                    chunks += kept
                }
            }
            true
        }
        return Section(chunks, join, reachesSongEnd)
    }

    companion object {
        /** How long before its section a decoder starts, to settle after the jump. */
        const val SETTLE_US = 1_000_000L

        /** The stretch that both decoders of a join must make alike. */
        const val JOIN_US = 250_000L

        /**
         * How long that stretch may get while it is silent. In sections of at least 6 s with 1,000,000
         * samples this is a third of a million samples, so [MOST_SAMPLES] holds it.
         */
        const val LONGEST_JOIN_US = 2_000_000L

        /**
         * Samples (all channels) that a section may keep, 6 MB; the last one, up to two sections long,
         * twice that. A planned section has at most 1,000,000 ([SideBySidePlan]) and its join.
         */
        const val MOST_SAMPLES = 1_500_000L

        /** The latest time of a packet in the pre-skip ([DecoderInputTimes]). */
        private const val START_US = 1L
        private const val CLOSE_WAIT_SECONDS = 10L
        private const val THREAD_NAME = "song-analysis-read"
    }
}
