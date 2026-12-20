package dev.musicplayer.music_player.analysis

import dev.musicplayer.music_player.trim.OggCutter
import dev.musicplayer.music_player.trim.TestOgg
import dev.musicplayer.music_player.trim.TrimRange
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

/**
 * An Opus song whose start was cut off, through models of Android's media reader and Opus decoder
 * that count samples as the real ones did on Android 16 (c2.android.opus.decoder).
 */
class DecoderInputTimesTest {
    @get:Rule
    val temp = TemporaryFolder()

    private class Song(val preSkip: Int, val packetCount: Int, val playedSamples: Int)

    private fun songCutTo(range: TrimRange): Song {
        val source = File(temp.root, "in.opus")
        source.writeBytes(TestOgg.join(TestOgg.opusPages(packets = 500)))
        val target = File(temp.root, "out.opus")
        OggCutter().cut(source, target, range)
        val pages = TestOgg.pagesOf(target.readBytes())
        val head = ByteBuffer.wrap(pages[0].body).order(ByteOrder.LITTLE_ENDIAN)
        val preSkip = head.getShort(10).toInt()
        val packetCount = TestOgg.packetsOf(pages).size - 2
        return Song(preSkip, packetCount, (pages.last().granule - preSkip).toInt())
    }

    /** The media reader's time for each packet: 0 as long as it is inside the pre-skip. */
    private fun readerTimesUs(song: Song): List<Long> = List(song.packetCount) { packet ->
        val playedSamples = (packet * TestOgg.PACKET_SAMPLES - song.preSkip).coerceAtLeast(0)
        playedSamples * 1_000_000L / TestOgg.RATE
    }

    /** How many samples the decoder gives: a packet with time 0 starts the pre-skip again. */
    private fun decodedSamples(song: Song, timesUs: List<Long>): Int {
        var toDrop = song.preSkip
        var given = 0
        for (timeUs in timesUs) {
            if (timeUs == 0L) toDrop = song.preSkip
            val dropped = minOf(toDrop, TestOgg.PACKET_SAMPLES)
            toDrop -= dropped
            given += TestOgg.PACKET_SAMPLES - dropped
        }
        return given
    }

    private fun assertWholeSongDecoded(range: TrimRange) {
        val song = songCutTo(range)
        val inputTimes = DecoderInputTimes()
        val samples = decodedSamples(song, readerTimesUs(song).map(inputTimes::next))
        // The decoder gives the last packet whole, also the part after the end.
        val extra = samples - song.playedSamples
        assertTrue("$extra samples too many", extra in 0 until TestOgg.PACKET_SAMPLES)
    }

    @Test
    fun anOpusSongKeepsItsStartAfterACut() {
        assertWholeSongDecoded(TrimRange(2000, 9000))
        assertWholeSongDecoded(TrimRange(2000, null))
        assertWholeSongDecoded(TrimRange(0, 9000))
    }

    @Test
    fun onlyTheFirstPacketHasTimeZero() {
        val inputTimes = DecoderInputTimes()
        assertEquals(listOf(0L, 1L, 1L, 13_500L), listOf(0L, 0L, 0L, 13_500L).map(inputTimes::next))
    }
}
