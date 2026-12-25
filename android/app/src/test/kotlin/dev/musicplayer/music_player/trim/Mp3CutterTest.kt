package dev.musicplayer.music_player.trim

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder

class Mp3CutterTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val frameCount = 400 // about 10.4 s
    private val leadingTag = TestMp3.id3v2("TIT2 made-up title")
    private val trailingApe = TestMp3.ape("Artist=Nobody")
    private val trailingId3v1 = TestMp3.id3v1("Made-up")

    private fun cut(bytes: ByteArray, startMs: Long, endMs: Long?): Pair<ByteArray, Long> {
        val source = File(temp.root, "in.mp3").apply { writeBytes(bytes) }
        val target = File(temp.root, "out.mp3")
        val durationMs = Mp3Cutter().cut(source, target, TrimRange(startMs, endMs)).durationMs
        return target.readBytes() to durationMs
    }

    private fun song(withInfo: Boolean = true) = TestMp3.file(
        leadingTag,
        if (withInfo) TestMp3.infoFrame(frameCount) else ByteArray(0),
        TestMp3.frames(frameCount),
        trailingApe,
        trailingId3v1,
    )

    /** The frame numbers in [audio] (each byte from [TestMp3.NUMBER_AT] on is the number + 1). */
    private fun frameNumbers(audio: ByteArray, from: Int, count: Int) =
        (0 until count).map { (audio[from + it * TestMp3.FRAME_BYTES + TestMp3.NUMBER_AT].toInt() and 0xFF) - 1 }

    @Test
    fun keepsTheTagsAtBothEndsAndOnlyTheFramesInTheRange() {
        val startFrame = TestMp3.framesFor(2000)
        val endFrame = TestMp3.framesFor(8000)
        val (out, durationMs) = cut(song(withInfo = false), 2000, 8000)
        val kept = endFrame - startFrame
        assertEquals(leadingTag.size + kept * TestMp3.FRAME_BYTES + trailingApe.size + trailingId3v1.size, out.size)
        assertArrayEquals(leadingTag, out.copyOfRange(0, leadingTag.size))
        assertArrayEquals(trailingApe + trailingId3v1, out.copyOfRange(out.size - trailingApe.size - 128, out.size))
        assertEquals((startFrame until endFrame).map { it % 200 }, frameNumbers(out, leadingTag.size, kept))
        assertEquals(kept * 1152L * 1000 / 44100, durationMs)
        assertTrue(durationMs in 5950..6050)
    }

    @Test
    fun rewritesTheInfoHeaderForTheNewLength() {
        val (out, _) = cut(song(), 2000, 8000)
        val kept = TestMp3.framesFor(8000) - TestMp3.framesFor(2000)
        val info = ByteBuffer.wrap(out, leadingTag.size, TestMp3.FRAME_BYTES).slice().order(ByteOrder.BIG_ENDIAN)
        assertEquals("Info", String(out, leadingTag.size + 36, 4, Charsets.US_ASCII))
        assertEquals(kept, info.getInt(36 + 8))
        val totalBytes = (kept + 1) * TestMp3.FRAME_BYTES
        assertEquals(totalBytes, info.getInt(36 + 12))
        // TOC: starts at the first audio frame, never goes down.
        val toc = (0 until 100).map { info.get(36 + 16 + it).toInt() and 0xFF }
        assertEquals(TestMp3.FRAME_BYTES * 256 / totalBytes, toc.first())
        assertTrue(toc.zipWithNext().all { (a, b) -> a <= b })
        val lame = 36 + 120
        // Both ends cut: no encoder delay and no end padding left.
        assertEquals(0, info.get(lame + 21).toInt())
        assertEquals(0, info.get(lame + 22).toInt())
        assertEquals(0, info.get(lame + 23).toInt())
        assertEquals(totalBytes, info.getInt(lame + 28))
        val frameBytes = ByteBuffer.wrap(out.copyOfRange(leadingTag.size, leadingTag.size + TestMp3.FRAME_BYTES))
        assertEquals(Mp3Cutter.crc16(frameBytes, 0, lame + 34), info.getShort(lame + 34).toInt() and 0xFFFF)
        val audioStart = leadingTag.size + TestMp3.FRAME_BYTES
        val audio = ByteBuffer.wrap(out)
        assertEquals(Mp3Cutter.crc16(audio, audioStart, audioStart + kept * TestMp3.FRAME_BYTES), info.getShort(lame + 32).toInt() and 0xFFFF)
    }

    @Test
    fun keepsTheEncoderDelayWhenOnlyTheEndIsCutAndThePaddingWhenOnlyTheStartIs() {
        fun delayAndPadding(out: ByteArray): Pair<Int, Int> {
            val lame = leadingTag.size + 36 + 120
            val b21 = out[lame + 21].toInt() and 0xFF
            val b22 = out[lame + 22].toInt() and 0xFF
            val b23 = out[lame + 23].toInt() and 0xFF
            return ((b21 shl 4) or (b22 shr 4)) to (((b22 and 0xF) shl 8) or b23)
        }
        assertEquals(TestMp3.ENCODER_DELAY to 0, delayAndPadding(cut(song(), 0, 5000).first))
        temp.root.listFiles()!!.forEach { it.delete() }
        assertEquals(0 to TestMp3.END_PADDING, delayAndPadding(cut(song(), 3000, null).first))
    }

    @Test
    fun anEndOfNullKeepsEveryFrameToTheEnd() {
        val (out, durationMs) = cut(song(withInfo = false), 0, null)
        assertArrayEquals(song(withInfo = false), out)
        assertEquals(frameCount * 1152L * 1000 / 44100, durationMs)
    }

    @Test
    fun skipsJunkBetweenFrames() {
        val bytes = TestMp3.file(TestMp3.frames(frameCount, junkAfter = 10))
        val (out, _) = cut(bytes, 1000, null)
        val startFrame = TestMp3.framesFor(1000)
        assertEquals((frameCount - startFrame) * TestMp3.FRAME_BYTES, out.size)
        assertEquals((startFrame until frameCount).map { it % 200 }, frameNumbers(out, 0, frameCount - startFrame))
    }

    @Test
    fun replacesAVbriHeaderWithAXingHeader() {
        val bytes = TestMp3.file(TestMp3.vbriFrame(), TestMp3.frames(frameCount))
        val (out, _) = cut(bytes, 0, 5000)
        assertEquals("Xing", String(out, 36, 4, Charsets.US_ASCII))
        assertEquals(TestMp3.framesFor(5000), ByteBuffer.wrap(out).getInt(36 + 8))
        // No VBRI left, and the header frame has no CRC.
        assertNull(Regex("VBRI").find(String(out, Charsets.ISO_8859_1)))
        assertEquals(0xFB, out[1].toInt() and 0xFF)
    }

    /** Both ends go to the nearest frame, which may leave less than the second the page allows. */
    @Test
    fun keepsExactlyOneSecondWhereverItStarts() {
        val songMs = frameCount * 1152 * 1000L / 44100
        for (startMs in 0..songMs - 1000 step 100) {
            val (_, durationMs) = cut(song(), startMs, startMs + 1000)
            assertTrue("from $startMs ms: $durationMs ms", durationMs in 950..1027)
        }
        val (_, untilTheEndMs) = cut(TestMp3.frames(frameCount), songMs - 1000, null)
        assertTrue("$untilTheEndMs ms", untilTheEndMs in 1000..1027)
    }

    @Test
    fun refusesToKeepLessThanOneSecond() {
        assertThrows(TrimTooShortException::class.java) { cut(song(), 2000, 2900) }
    }

    @Test
    fun refusesAFileThatChangesItsSampleRate() {
        val song = TestMp3.frames(200)
        val other = TestMp3.framesAt48Khz(200)
        val joined = mapOf(
            "the second half" to song + other,
            "the middle" to song + other + song,
            "after a tag of its own" to song + TestMp3.id3v2("TIT2 the second song") + other,
            "one frame" to song + TestMp3.framesAt48Khz(1) + song,
            "the last frame" to song + TestMp3.framesAt48Khz(1),
        )
        for ((what, bytes) in joined) {
            temp.root.listFiles()!!.forEach { it.delete() }
            assertThrows(what, TrimCutException::class.java) { cut(bytes, 1000, 4000) }
        }
    }

    @Test
    fun aCutOffLastFrameIsNoOtherStream() {
        val (_, durationMs) = cut(TestMp3.frames(frameCount) + TestMp3.frame(1).copyOf(200), 0, null)
        assertEquals(frameCount * 1152L * 1000 / 44100, durationMs)
    }

    @Test
    fun refusesAFileWithoutFrames() {
        val error = assertThrows(TrimCutException::class.java) { cut(TestMp3.id3v2("only a tag") + ByteArray(5000), 0, null) }
        assertNotNull(error.message)
    }

    @Test
    fun theFrameListOfALongSongIsPlainNumbers() {
        val frames = 50_000
        val bytes = ByteBuffer.wrap(TestMp3.frames(frames))
        val headerBytes = allocatedBytes { repeat(frames) { Mp3FrameHeader.parse(bytes, it * TestMp3.FRAME_BYTES) } }
        val readBytes = allocatedBytes { assertEquals(frames, Mp3Layout.read(bytes).frameCount) }
        val perFrame = (readBytes - headerBytes) / frames
        println("MP3 layout: $perFrame bytes per frame for the lists")
        assertTrue("$perFrame bytes per frame", perFrame < MOST_LIST_BYTES_PER_FRAME)
    }

    private companion object {
        /** Two plain numbers (8 bytes), with the lists' growing and the last copy; as objects it was over 50. */
        const val MOST_LIST_BYTES_PER_FRAME = 40
    }

    /** A made-up tag whose size is "-00015" sent the search for the end of the sound round and round. */
    @Test(timeout = 10_000)
    fun aLyricsTagWithANegativeSizeIsNoTag() {
        // An APE tag without a header, around "LYRICSBEGIN": the lyrics tag's end is then where that word starts.
        val apeEnd = ByteBuffer.allocate(32).order(ByteOrder.LITTLE_ENDIAN)
            .put("APETAGEX".toByteArray()).putInt(2_000).putInt(32 + "LYRICSBEGIN".length).array()
        val lyrics = ByteArray(2_000) + "-00015LYRICS200".toByteArray()
        val bytes = ByteBuffer.wrap(lyrics + "LYRICSBEGIN".toByteArray() + apeEnd)
        assertEquals(lyrics.size, Mp3Layout.trailingTagsStart(bytes, floor = 0))
        val real = "LYRICSBEGINabcd000015LYRICS200".toByteArray()
        assertEquals(2_000, Mp3Layout.trailingTagsStart(ByteBuffer.wrap(ByteArray(2_000) + real), floor = 0))
    }
}
