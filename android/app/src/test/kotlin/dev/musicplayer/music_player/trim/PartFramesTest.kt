package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.analysis.AudioDecodeException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class PartFramesTest {
    /**
     * Decodes a song of [songFrames] frames in chunks of [chunk] frames (as a decoder gives them,
     * each with its own time) in parts split at [splits], each part starting [settle] frames early
     * as after a seek. [late] makes a part's decoder start that many frames after its start;
     * [lost] leaves out the chunks that start in that range of frames.
     */
    private fun decode(
        songFrames: Long,
        splits: List<Long>,
        chunk: Int = 1024,
        settle: Long = 8820,
        late: Map<Int, Long> = emptyMap(),
        lost: LongRange = LongRange.EMPTY,
    ): List<PartFrames> {
        val bounds = listOf(0L) + splits + songFrames
        return bounds.zipWithNext().mapIndexed { index, (from, to) ->
            val part = PartFrames(from.takeIf { index > 0 }, to.takeIf { index < splits.size })
            // A seek lands on a chunk's start at or before where it was asked to.
            var frame = ((from - settle).coerceAtLeast(0) / chunk) * chunk + (late[index] ?: 0)
            while (frame < songFrames && frame < to) {
                val frames = minOf(chunk.toLong(), songFrames - frame).toInt()
                if (frame !in lost) part.add(frame, frames)
                frame += frames
            }
            part
        }
    }

    @Test
    fun partsAddUpToTheWholeSong() {
        val song = 10_584_000L // 4 minutes at 44.1 kHz
        assertEquals(song, PartFrames.total(decode(song, emptyList())))
        assertEquals(song, PartFrames.total(decode(song, listOf(2_646_000, 5_292_000, 7_938_000))))
        assertEquals(song, PartFrames.total(decode(song, listOf(1000, 2_000_001), chunk = 4608)))
    }

    @Test
    fun soundLostInsideAPartMakesTheSongShorter() {
        val song = 10_584_000L
        val lostChunks = 4_000_000L until 4_000_000L + 10 * 1024
        val parts = decode(song, listOf(2_646_000, 5_292_000, 7_938_000), lost = lostChunks)
        assertEquals(song - 10 * 1024, PartFrames.total(parts))
    }

    @Test
    fun aPartThatBeganLateIsNotCounted() {
        val parts = decode(10_584_000L, listOf(2_646_000, 5_292_000), late = mapOf(1 to 20 * 1024))
        assertThrows(AudioDecodeException::class.java) { PartFrames.total(parts) }
    }

    @Test
    fun aPartMustBeginItsSettleTimeEarly() {
        // An Opus decoder's first chunk after a seek holds fewer frames than its time says.
        val tooClose = PartFrames(48_000, null, settleFrames = 4800)
        tooClose.add(48_000 - 312, 648)
        val first = PartFrames(null, 48_000).apply { add(0, 48_000) }
        assertThrows(AudioDecodeException::class.java) { PartFrames.total(listOf(first, tooClose)) }
        val settled = PartFrames(48_000, null, settleFrames = 4800).apply { add(48_000 - 4800, 4800 + 960) }
        assertEquals(48_960, PartFrames.total(listOf(first, settled)))
    }

    @Test
    fun aPartThatStoppedEarlyIsNotCounted() {
        // Part 1's decoder gave nothing from 5,000,000 on, though part 2 has sound after it.
        val parts = decode(10_584_000L, listOf(2_646_000, 5_292_000), lost = 5_000_000L until 5_292_000L)
        assertThrows(AudioDecodeException::class.java) { PartFrames.total(parts) }
        val silentMiddle = decode(10_584_000L, listOf(2_646_000, 5_292_000), lost = 2_646_000L until 5_292_000L)
        assertThrows(AudioDecodeException::class.java) { PartFrames.total(silentMiddle) }
    }

    @Test
    fun aSongShorterThanItsFileSaidEndsWithEmptyParts() {
        // The file said 4 minutes; its sound ends after 1 minute, inside part 0.
        val bounds = listOf(2_646_000L, 5_292_000L, 7_938_000L)
        val parts = decode(2_646_000L - 5000, bounds)
        assertEquals(2_646_000L - 5000, PartFrames.total(parts))
    }

    @Test
    fun aSilentPartAfterOneThatWentOnToItsEndIsNotCounted() {
        // Part 2's seek failed without a word: it gave no sound, so it never learned its range.
        val first = PartFrames(null, 48_000).apply { add(0, 48_000) }
        val second = PartFrames(48_000, 96_000).apply { add(48_000 - 4800, 4800 + 48_000) }
        assertThrows(AudioDecodeException::class.java) { PartFrames.total(listOf(first, second, PartFrames(null, null))) }
        // The sound ended inside part 2, so part 3 truly lies past it.
        val endsInside = PartFrames(48_000, 96_000).apply { add(48_000 - 4800, 4800 + 20_000) }
        assertEquals(68_000, PartFrames.total(listOf(first, endsInside, PartFrames(null, null))))
    }

    @Test
    fun framesBeforeTimeZeroCountInTheFirstPart() {
        val first = PartFrames(null, 4096)
        first.add(-1024, 1024) // an AAC decoder's priming frames
        first.add(0, 4096)
        val second = PartFrames(4096, null)
        second.add(0, 4096)
        second.add(4096, 1000)
        assertEquals(1024 + 4096 + 1000, PartFrames.total(listOf(first, second)))
    }
}
