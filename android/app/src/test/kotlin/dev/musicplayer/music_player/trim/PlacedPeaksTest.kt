package dev.musicplayer.music_player.trim

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.random.Random

class PlacedPeaksTest {
    @Test
    fun partsDecodedSideBySideGiveTheSameWaveformAsOneReadFromStartToEnd() {
        val random = Random(7)
        val song = FloatArray(2 * 50_000) { random.nextFloat() * 2 - 1 } // stereo
        val whole = WaveformPeaks(framesPerBlock = 1024).apply { add(song, 50_000, 2) }.levels()
        // Three parts in any order, each starting a little early (as after a seek) with chunks of
        // odd sizes; the early frames are garbage a decoder gives before it has settled.
        val merged = PlacedPeaks(1024)
        for ((start, end) in listOf(30_000 to 50_000, 0 to 17_000, 17_000 to 30_000)) {
            val part = PlacedPeaks(1024)
            var frame = (start - 900).coerceAtLeast(0)
            while (frame < end) {
                val frames = minOf(777, 50_000 - frame)
                val chunk = song.copyOfRange(frame * 2, (frame + frames) * 2)
                if (frame < start) chunk.fill(5f, 0, minOf(frames, start - frame) * 2)
                part.add(frame.toLong(), chunk, frames, 2, fromFrame = start.toLong())
                frame += frames
            }
            merged.merge(part)
        }
        assertArrayEquals(whole, merged.levels())
    }

    @Test
    fun framesBeforeTheSongStartAreLeftOut() {
        val peaks = PlacedPeaks(2)
        peaks.add(-2, floatArrayOf(9f, 9f, 0.5f, 0.25f, 1f), 5, 1)
        assertEquals(listOf(128, 255), peaks.levels().map { it.toInt() and 0xFF })
    }

    @Test
    fun theLastPartRunsToTheEnd() {
        assertEquals(
            listOf(SongPart(0, 100), SongPart(100, 200), SongPart(200, null)),
            PlacedPeaks.partsOf(300, 3),
        )
    }
}
