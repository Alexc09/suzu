package dev.musicplayer.music_player.trim

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** With Robolectric, as Media3's reader of the Vorbis headers needs Android's `Build`. */
@RunWith(RobolectricTestRunner::class)
class OggCutterTest {
    @get:Rule
    val temp = TemporaryFolder()

    /** 10 s, less half a packet and the pre-skip. */
    private val opusPackets = 500
    private val opusSong = TestOgg.join(TestOgg.opusPages(opusPackets))

    /**
     * 4 s of made-up tones at 22,050 Hz with short and long blocks, a title, an artist and a
     * made-up cover. Made with libvorbis, put into pages by ffmpeg.
     */
    private val vorbisSong = javaClass.getResourceAsStream("/trim/tone.ogg")!!.readBytes()

    private fun source(bytes: ByteArray) = File(temp.root, "in.ogg").apply { writeBytes(bytes) }

    private fun cut(bytes: ByteArray, startMs: Long, endMs: Long?): Pair<List<TestOgg.Page>, Long> {
        val target = File(temp.root, "out.ogg")
        val durationMs = OggCutter().cut(source(bytes), target, TrimRange(startMs, endMs)).durationMs
        return TestOgg.pagesOf(target.readBytes()) to durationMs
    }

    private fun canCut(bytes: ByteArray): Boolean =
        RandomAccessFile(source(bytes), "r").use { OggCutter().canCut(it.channel) }

    private fun preSkipOf(pages: List<TestOgg.Page>): Int =
        ByteBuffer.wrap(pages[0].body).order(ByteOrder.LITTLE_ENDIAN).getShort(10).toInt()

    private fun assertWholeStream(pages: List<TestOgg.Page>) {
        assertEquals(pages.indices.toList(), pages.map { it.sequence })
        assertEquals(1, pages.map { it.serial }.distinct().size)
        assertEquals(2, pages.first().flags)
        assertEquals(listOf(pages.lastIndex), pages.indices.filter { pages[it].flags and 4 != 0 })
        val times = pages.drop(3).map { it.granule }
        assertEquals(times.sorted(), times)
    }

    private fun opusNumbers(pages: List<TestOgg.Page>): List<Int> =
        TestOgg.packetsOf(pages).drop(2).map { ByteBuffer.wrap(it).getInt(1) }

    @Test
    fun opusIsExactAtBothEnds() {
        val ranges =
            listOf(0L to 4000L, 3333L to null, 3333L to 7777L, 10L to 1010L, 5000L to 6000L)
        for ((startMs, endMs) in ranges) {
            val (pages, durationMs) = cut(opusSong, startMs, endMs)
            assertWholeStream(pages)
            val numbers = opusNumbers(pages)
            assertEquals((numbers.first()..numbers.last()).toList(), numbers)
            // The time in the old file of the first and the last sample that is played.
            val oldStart =
                numbers.first() * TestOgg.PACKET_SAMPLES + preSkipOf(pages) - TestOgg.PRE_SKIP
            val played = (pages.last().granule - preSkipOf(pages)).toInt()
            val wholeSong =
                opusPackets * TestOgg.PACKET_SAMPLES - TestOgg.PACKET_SAMPLES / 2 - TestOgg.PRE_SKIP
            assertEquals(startMs.toInt() * 48, oldStart)
            assertEquals(endMs?.let { it.toInt() * 48 } ?: wholeSong, oldStart + played)
            assertEquals(played / 48L, durationMs)
            // The decoder gets 80 ms or more before the first played sample, or all there is. Not a
            // packet more than that: players count it in the time they show.
            val preSkip = preSkipOf(pages)
            assertTrue("$preSkip", preSkip >= 3840 || numbers.first() == 0)
            assertTrue("$preSkip", preSkip < 3840 + TestOgg.PACKET_SAMPLES)
            // No packet more than needed at the end.
            val unused = numbers.size * TestOgg.PACKET_SAMPLES - pages.last().granule
            assertTrue(unused < TestOgg.PACKET_SAMPLES)
        }
    }

    @Test
    fun opusKeepsTheTagsAndEveryPacketByteForByte() {
        val (pages, _) = cut(opusSong, 3333, 7777)
        val packets = TestOgg.packetsOf(pages)
        assertArrayEquals(TestOgg.opusTags, packets[1])
        // Only the pre-skip in the first packet is new.
        ByteBuffer.wrap(packets[0]).order(ByteOrder.LITTLE_ENDIAN)
            .putShort(10, TestOgg.PRE_SKIP.toShort())
        assertArrayEquals(TestOgg.opusHead(), packets[0])
        opusNumbers(pages).forEachIndexed { i, number ->
            assertArrayEquals(TestOgg.opusPacket(number), packets[i + 2])
        }
    }

    @Test
    fun aCutOpusFileCanBeCutAgain() {
        cut(opusSong, 3333, 7777)
        val (pages, durationMs) = cut(File(temp.root, "out.ogg").readBytes(), 1000, 2500)
        assertEquals(1500L, durationMs)
        val firstPacketStart = opusNumbers(pages).first() * TestOgg.PACKET_SAMPLES
        assertEquals(4333 * 48, firstPacketStart + preSkipOf(pages) - TestOgg.PRE_SKIP)
    }

    @Test
    fun takesPageTimesRoundedToMilliseconds() {
        // As in files made from WebM.
        val (_, durationMs) =
            cut(TestOgg.join(TestOgg.opusPages(opusPackets) { it + 24 }), 2000, 5000)
        assertEquals(3000L, durationMs)
    }

    @Test
    fun vorbisKeepsWholePacketsAndEndsExactly() {
        val old = TestOgg.packetsOf(TestOgg.pagesOf(vorbisSong))
        val ranges = listOf(0L to 2000L, 1300L to null, 1300L to 3100L, 2000L to 3000L)
        for ((startMs, endMs) in ranges) {
            val (pages, durationMs) = cut(vorbisSong, startMs, endMs)
            assertWholeStream(pages)
            val packets = TestOgg.packetsOf(pages)
            for (i in 0 until 3) assertArrayEquals(old[i], packets[i])
            val first = (3..old.size).first { old[it].contentEquals(packets[3]) }
            for (i in 3 until packets.size) assertArrayEquals(old[first + i - 3], packets[i])
            val wantedMs = (endMs ?: 4000) - startMs
            // The start is at most one block (1024 samples) early, never late.
            assertTrue("$durationMs for $wantedMs", durationMs in wantedMs..wantedMs + 47)
            assertEquals(durationMs, pages.last().granule * 1000 / 22_050)
            if (startMs == 0L) assertEquals(wantedMs, durationMs)
        }
    }

    @Test
    fun refusesDamagedFilesAndPartsOfFiles() {
        val pages = TestOgg.opusPages(opusPackets)
        val flipped = opusSong.copyOf().also { it[opusSong.size / 2]++ }
        val broken = mapOf(
            "a changed byte" to flipped,
            "cut off in a page" to opusSong.copyOf(opusSong.size - 10),
            "cut off after a page" to TestOgg.join(pages.dropLast(1)),
            "a page is missing" to TestOgg.join(pages.filterIndexed { i, _ -> i != 5 }),
            "a gap in the times" to TestOgg.join(
                TestOgg.opusPages(opusPackets) { if (it > 200_000) it + 960 else it },
            ),
            "a late start" to TestOgg.join(TestOgg.opusPages(opusPackets) { it + 48_000 }),
            "bytes after the end" to opusSong + ByteArray(10),
            "a damaged Vorbis file" to vorbisSong.copyOf(vorbisSong.size / 2),
        )
        for ((what, bytes) in broken) {
            assertFalse(what, canCut(bytes))
            assertThrows(what, TrimCutException::class.java) { cut(bytes, 1000, 3000) }
        }
    }

    @Test
    fun refusesMoreThanOneStreamAndOtherCodecs() {
        assertTrue(canCut(opusSong))
        assertTrue(canCut(vorbisSong))
        assertFalse("a chain", canCut(opusSong + opusSong))
        val other = TestOgg.page(2, 0, 0, listOf(19), TestOgg.opusHead(), serial = 5)
        val pages = TestOgg.opusPages(opusPackets)
        assertFalse("a mix", canCut(TestOgg.join(pages.take(1) + other + pages.drop(1))))
        assertFalse(
            "FLAC in Ogg", canCut(TestOgg.page(6, 0, 0, listOf(9), "\u007FFLACmade".toByteArray())),
        )
    }

    @Test
    fun refusesLessThanOneSecond() {
        assertThrows(TrimTooShortException::class.java) { cut(opusSong, 4000, 4900) }
        assertThrows(TrimTooShortException::class.java) { cut(opusSong, 9500, null) }
    }
}
