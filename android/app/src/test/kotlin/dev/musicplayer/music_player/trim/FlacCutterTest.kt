package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.trim.TestFlac.RATE
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import kotlin.math.abs

class FlacCutterTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val stereo16 = TestFlac.Format()
    private val seekTable = 3 to ByteArray(18) { 1 }
    private val tags = 4 to "made-up tags".toByteArray()
    private val cover = 6 to ByteArray(5000) { it.toByte() }

    /** 10.05 s: 200 frames of 50 ms and a short last one. */
    private val fixedSizes = List(200) { 200 } + 199

    private fun source(bytes: ByteArray) = File(temp.root, "in.flac").apply { writeBytes(bytes) }

    private fun cut(bytes: ByteArray, startMs: Long, endMs: Long?): Pair<ByteArray, Long> {
        val target = File(temp.root, "out.flac")
        val durationMs = FlacCutter().cut(source(bytes), target, TrimRange(startMs, endMs)).durationMs
        return target.readBytes() to durationMs
    }

    private fun canCut(bytes: ByteArray): Boolean =
        RandomAccessFile(source(bytes), "r").use { FlacCutter().canCut(it.channel) }

    /** Checks that [out] holds an unbroken run of the source's samples, and gives its place. */
    private fun keptSamples(out: ByteArray, format: TestFlac.Format): IntRange {
        val read = TestFlac.samplesOf(out, format)
        val first = read.samples[0][0]
        val count = read.samples[0].size
        read.samples.forEachIndexed { channel, samples ->
            assertEquals(List(count) { first + it + channel }, samples)
        }
        assertEquals(count.toLong(), read.declaredSamples())
        assertTrue(read.isMd5Unknown())
        return first until first + count
    }

    @Test
    fun keepsTheSamplesInTheRangeInEveryFormat() {
        val formats = listOf(
            TestFlac.Format(channels = 1, bits = 16),
            TestFlac.Format(channels = 2, bits = 16),
            TestFlac.Format(channels = 2, bits = 24),
            TestFlac.Format(channels = 1, bits = 24, isVariable = true),
            TestFlac.Format(channels = 2, bits = 16, isVariable = true),
        )
        for (format in formats) {
            val variableSizes = List(80) { if (it % 3 == 0) 200 else 650 }
            val sizes = if (format.isVariable) variableSizes else fixedSizes
            val song = TestFlac.file(format, sizes)
            val ranges = listOf(0L to 4000L, 2000L to null, 2000L to 8000L, 3010L to 5040L)
            for ((startMs, endMs) in ranges) {
                val (out, durationMs) = cut(song, startMs, endMs)
                val kept = keptSamples(out, format)
                val wantedStart = startMs.toInt() * RATE / 1000
                val wantedEnd = endMs?.let { it.toInt() * RATE / 1000 } ?: sizes.sum()
                assertTrue(abs(kept.first - wantedStart) <= sizes.max() / 2)
                assertTrue(abs(kept.last + 1 - wantedEnd) <= sizes.max() / 2)
                assertEquals(kept.count() * 1000L / RATE, durationMs)
            }
        }
    }

    @Test
    fun keepsTheTagsTheCoverAndWhatStandsAroundTheStream() {
        val id3v2 = TestMp3.id3v2("TIT2 made-up title")
        val id3v1 = TestMp3.id3v1("Made-up")
        val song = TestFlac.file(stereo16, fixedSizes, listOf(tags, seekTable, cover))
        val (out, _) = cut(id3v2 + song + id3v1, 2000, 8000)
        assertArrayEquals(id3v2, out.copyOfRange(0, id3v2.size))
        assertArrayEquals(id3v1, out.copyOfRange(out.size - id3v1.size, out.size))
        val stream = out.copyOfRange(id3v2.size, out.size - id3v1.size)
        keptSamples(stream, stereo16)
        val blocks = TestFlac.samplesOf(stream, stereo16).blocks
        // The seek table's places would be wrong after a cut.
        assertEquals(listOf(0, 4, 6), blocks.map { it.first })
        assertEquals(tags.second.toList(), blocks[1].second)
        assertEquals(cover.second.toList(), blocks[2].second)
    }

    @Test
    fun theLastBlockMarkMovesWhenTheSeekTableWasLast() {
        val (out, _) = cut(TestFlac.file(stereo16, fixedSizes, listOf(tags, seekTable)), 2000, 8000)
        assertEquals(listOf(0, 4), TestFlac.samplesOf(out, stereo16).blocks.map { it.first })
    }

    @Test
    fun aPartOfOneSecondIsNeverCutShorter() {
        // Frames of 150 ms: 1130 goes to 1200 and 2130 to 2100, which is only 900 ms.
        val song = TestFlac.file(stereo16, List(70) { 600 })
        val (out, durationMs) = cut(song, 1130, 2130)
        assertEquals(4800 until 9000, keptSamples(out, stereo16))
        assertEquals(1050L, durationMs)
        // At the song's end there is nothing after it: the start moves back.
        val (atTheEnd, _) = cut(song, 9480, null)
        assertEquals(37_800 until 42_000, keptSamples(atTheEnd, stereo16))
        assertThrows(TrimTooShortException::class.java) { cut(song, 4000, 4900) }
        assertThrows(TrimTooShortException::class.java) { cut(song, 9600, null) }
    }

    @Test
    fun refusesDamagedAndCutOffFiles() {
        val song = TestFlac.file(stereo16, fixedSizes)
        val flipped = song.copyOf().also { it[song.size / 2] = (it[song.size / 2] + 1).toByte() }
        val withoutLastFrame =
            TestFlac.file(stereo16, List(200) { 200 }, declared = fixedSizes.sum())
        val broken = mapOf(
            "a changed byte" to flipped,
            "half of it" to song.copyOf(song.size / 2),
            "the last byte is missing" to song.copyOf(song.size - 1),
            "the last frame is missing" to withoutLastFrame,
            // Zeros keep a right CRC right, so only looking for one is not enough.
            "one zero after the end" to song + ByteArray(1),
            "one zero between frames" to withZeroAfterFrame(song, stereo16, 100),
            // A cut that took the zero for sound: the CRC fits, but the frame is too long.
            "a zero inside a frame" to withZeroInLastFrame(song),
            "zeros after the end" to song + ByteArray(50),
            "bytes after the end" to song + "not a tag".toByteArray(),
        )
        for ((what, bytes) in broken) {
            assertThrows(what, TrimCutException::class.java) { cut(bytes, 1000, 3000) }
        }
    }

    private fun withZeroAfterFrame(song: ByteArray, format: TestFlac.Format, frames: Int): ByteArray {
        val end = TestFlac.file(format, List(frames) { 200 }).size
        return song.copyOf(end) + 0 + song.copyOfRange(end, song.size)
    }

    /** The last frame with one more zero at its end, which its new CRC covers. */
    private fun withZeroInLastFrame(song: ByteArray): ByteArray {
        val lastFrame = TestFlac.file(stereo16, List(200) { 200 }).size
        val frame = song.copyOfRange(lastFrame, song.size - 2) + 0
        val crc = HighBitFirstCrc.FLAC_FRAME.of(frame)
        return song.copyOf(lastFrame) + frame + (crc shr 8).toByte() + crc.toByte()
    }

    /**
     * 3 s of two made-up tones with noise at 8 kHz, packed by the reference encoder (frames of 1152
     * samples): fixed and linear prediction, left/side, right/side and mid/side, 24 bits, 16 bits
     * of which the lowest 4 are always 0, and silence at the end.
     */
    @Test
    fun readsEveryKindOfPackedSound() {
        for (name in listOf("fast", "best", "24-bit", "12-in-16-bit")) {
            val song = javaClass.getResourceAsStream("/trim/tones-$name.flac")!!.readBytes()
            val bytes = ByteBuffer.wrap(song)
            assertEquals(name, 24_000L, FlacLayout.read(bytes).sampleCount)
            val (out, durationMs) = cut(song, 1000, 2500)
            assertTrue(name, durationMs in 1350L..1650L)
            assertEquals(name, durationMs, FlacLayout.read(ByteBuffer.wrap(out)).sampleCount / 8)
        }
    }

    @Test
    fun saysWhichFilesItCanCut() {
        assertTrue(canCut(TestFlac.file(stereo16, fixedSizes)))
        assertFalse(canCut("not a song".toByteArray()))
        // Frames of 0.5 s: no edge near enough to the chosen time.
        assertFalse(canCut(TestFlac.file(stereo16, List(20) { RATE / 2 })))
    }

    @Test
    fun manyBigPicturesAreNotReadIntoMemoryToCheckThem() {
        val pictures = List(4) { number -> 6 to ByteArray(4_000_000) { (it + number).toByte() } }
        val song = source(TestFlac.file(stereo16, fixedSizes, pictures))
        val target = File(temp.root, "out.flac")
        val pictureBytes = pictures.sumOf { (_, content) -> content.size }

        val allocated = allocatedBytes { FlacCutter().cut(song, target, TrimRange(0, 5000)) }
        println("FLAC cut: $allocated bytes allocated for $pictureBytes bytes of pictures")

        // Each picture is copied once, on its own, to write it. The check of old and new makes no copy.
        assertTrue("$allocated bytes for $pictureBytes of pictures", allocated < pictureBytes * 1.5)
        assertEquals(pictures.map { (type, content) -> type to content.toList() }, TestFlac.samplesOf(target.readBytes(), stereo16).blocks.drop(1))
    }

    @Test
    fun viewsOfAFileAreEqualOnlyWhenEveryByteIs() {
        val bytes = ByteBuffer.wrap(byteArrayOf(9, 1, 2, 3, 1, 2, 3, 1, 2, 4))
        assertEquals(bytes.viewOf(1, 4), bytes.viewOf(4, 7))
        assertFalse(bytes.viewOf(1, 4) == bytes.viewOf(7, 10))
        assertFalse(bytes.viewOf(1, 4) == bytes.viewOf(4, 6))
    }
}
