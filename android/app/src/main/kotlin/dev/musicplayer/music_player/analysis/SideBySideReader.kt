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
 *
 * Memory is bounded: at most [decoders] + 2 sections are held.
 */
internal class SideBySideReader(
    private val source: SectionSource,
    private val decoders: Int,
    private val sectionUs: Long,
) {
    private class Kept(val timeUs: Long, val samples: FloatArray, val frames: Int, val channels: Int, val sampleRate: Int) {
        fun isSameAs(other: Kept) = timeUs == other.timeUs && frames == other.frames && channels == other.channels &&
            sampleRate == other.sampleRate && samples.contentEquals(other.samples)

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
        val mostUs = startUs + LAST_SECTION_MOST * sectionUs
        val chunks = ArrayList<Kept>()
        val join = ArrayList<Kept>()
        var reachesSongEnd = true
        val thread = Thread.currentThread()
        source.read((startUs - SETTLE_US).coerceAtLeast(0), thread::isInterrupted) { chunk ->
            // A file longer than it says must not fill the memory.
            if (chunk.timeUs > mostUs) throw AudioDecodeException("The song is longer than it says")
            val isInJoin = join.isNotEmpty() || chunk.timeUs >= endUs
            if (isInJoin && chunk.timeUs >= endUs + JOIN_US) {
                reachesSongEnd = false
                return@read false
            }
            if (isInJoin || index == 0 || chunks.isNotEmpty() || chunk.timeUs >= startUs) {
                val kept = with(chunk) { Kept(timeUs, samples.copyOf(frames * channels), frames, channels, sampleRate) }
                if (isInJoin) join += kept else chunks += kept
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

        /** The last section may run to this many sections' length: it is up to 2 long, and a declared length can be short. */
        private const val LAST_SECTION_MOST = 3
        private const val CLOSE_WAIT_SECONDS = 10L
        private const val THREAD_NAME = "song-analysis-read"
    }
}
