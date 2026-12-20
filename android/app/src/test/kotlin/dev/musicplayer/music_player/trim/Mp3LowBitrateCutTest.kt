package dev.musicplayer.music_player.trim

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import kotlin.random.Random

/**
 * Small MP3 frames, whose sound begins many frames back (the bit reservoir). The made-up frames
 * hold random bytes and reach back as far as they may, as encoders do at low bitrates.
 */
class Mp3LowBitrateCutTest {
    @get:Rule
    val temp = TemporaryFolder()

    /** Frames of one kind: the frame [header], and [sideBytes] of side information. */
    private class Kind(
        val header: ByteArray,
        val sideBytes: Int,
        val sampleRate: Int,
        val samples: Int,
        val longestReach: Int,
    ) {
        val frameBytes = Mp3FrameHeader.parse(ByteBuffer.wrap(header), 0)!!.frameBytes
        val soundBytes = frameBytes - 4 - sideBytes
        fun msOf(frames: Int) = frames * samples * 1000L / sampleRate
    }

    private fun headerOf(vararg bytes: Int) = ByteArray(4) { bytes[it].toByte() }
    private val at32kbps = Kind(headerOf(0xFF, 0xFB, 0x10, 0x00), 32, 44_100, 1152, 511)
    private val at32kbpsMono = Kind(headerOf(0xFF, 0xFB, 0x10, 0xC0), 17, 44_100, 1152, 511)
    private val at128kbps = Kind(headerOf(0xFF, 0xFB, 0x90, 0x00), 32, 44_100, 1152, 511)
    private val at16kbps16kHz = Kind(headerOf(0xFF, 0xF3, 0x28, 0x00), 17, 16_000, 576, 255)
    private val at8kbps8kHz = Kind(headerOf(0xFF, 0xE3, 0x18, 0xC0), 9, 8_000, 576, 255)

    private fun frames(kind: Kind, count: Int): ByteArray {
        val random = Random(7)
        return ByteArrayOutputStream().apply {
            for (number in 0 until count) {
                val frame = random.nextBytes(kind.frameBytes)
                // No 0xFF, which could look like a frame header.
                for (i in frame.indices) if (frame[i].toInt() == -1) frame[i] = 0
                kind.header.copyInto(frame)
                val reach = minOf(number * kind.soundBytes, kind.longestReach)
                if (kind.longestReach == 511) {
                    frame[4] = (reach shr 1).toByte()
                    frame[5] = ((reach and 1) shl 7).toByte()
                } else {
                    frame[4] = reach.toByte()
                }
                write(frame)
            }
        }.toByteArray()
    }

    /** The bytes that the decoder of [layout] gets for each frame; null when some are missing. */
    private fun soundOfFrames(bytes: ByteArray, layout: Mp3Layout): List<List<Byte>?> {
        var before = emptyList<Byte>()
        return layout.frameOffsets.indices.map { index ->
            val offset = layout.frameOffsets[index]
            val header = Mp3FrameHeader.parse(ByteBuffer.wrap(bytes), offset)!!
            val first = bytes[offset + 4].toInt() and 0xFF
            val second = bytes[offset + 5].toInt() and 0xFF
            val reach = if (header.version == 1) (first shl 1) or (second shr 7) else first
            val own = bytes.slice(offset + header.xingOffset until layout.frameEnds[index])
            val sound = if (reach <= before.size) before.takeLast(reach) + own else null
            before = (before + own).takeLast(511)
            sound
        }
    }

    private class Result(val bytes: ByteArray, val layout: Mp3Layout, val length: CutLength)

    private fun cut(bytes: ByteArray, startMs: Long, endMs: Long?): Result {
        val source = File(temp.root, "in.mp3").apply { writeBytes(bytes) }
        val target = File(temp.root, "out.mp3")
        val length = Mp3Cutter().cut(source, target, TrimRange(startMs, endMs))
        val out = target.readBytes()
        return Result(out, Mp3Layout.read(ByteBuffer.wrap(out)), length)
    }

    private fun xingFrames(result: Result): Int {
        val header = result.layout.headerFrame as Mp3HeaderFrame.Xing
        return ByteBuffer.wrap(result.bytes).getInt(header.offset + header.tagOffset + 8)
    }

    @Test
    fun everyKeptFrameGetsTheSoundThatBeganInTheFramesBefore() {
        for (kind in listOf(at32kbps, at32kbpsMono, at16kbps16kHz, at8kbps8kHz)) {
            val song = frames(kind, 400)
            val old = soundOfFrames(song, Mp3Layout.read(ByteBuffer.wrap(song)))
            val result = cut(song, 3000, 8000)
            val new = soundOfFrames(result.bytes, result.layout)
            val first = old.indexOf(new[1])
            assertTrue("starts near 3 s: $first", kind.msOf(first) in 2960..3040)
            assertEquals(old.subList(first, first + new.size - 1), new.drop(1))
            // The one frame before them is silent: nothing is set in its side information.
            val carrier = result.layout.frameOffsets[0]
            val side = result.bytes.copyOfRange(carrier + 4, carrier + 4 + kind.sideBytes)
            assertArrayEquals(ByteArray(kind.sideBytes), side)
            // It has another bitrate, so the file says how many frames it has.
            assertEquals(new.size, xingFrames(result))
            assertEquals(kind.msOf(new.size), result.length.durationMs)
        }
    }

    @Test
    fun aCutLowBitrateFileCanBeCutAgain() {
        val song = frames(at32kbps, 400)
        val old = soundOfFrames(song, Mp3Layout.read(ByteBuffer.wrap(song)))
        val again = cut(cut(song, 3000, null).bytes, 2000, 5000)
        val new = soundOfFrames(again.bytes, again.layout).drop(1)
        val first = old.indexOf(new[0])
        assertEquals(old.subList(first, first + new.size), new)
        assertEquals(again.layout.frameCount, xingFrames(again))
    }

    @Test
    fun leavesOutTheSilentFrameWithTheEncoderDelayWhereTheSongHasOne() {
        val result = cut(TestMp3.infoFrame(400) + frames(at32kbps, 400), 3000, null)
        val header = result.layout.headerFrame as Mp3HeaderFrame.Xing
        val lame = header.offset + header.tagOffset + 120
        val delay = ((result.bytes[lame + 21].toInt() and 0xFF) shl 4) or
            ((result.bytes[lame + 22].toInt() and 0xF0) shr 4)
        assertEquals(1152, delay)
        assertEquals(result.layout.frameCount, xingFrames(result))
        val music = ByteBuffer.wrap(result.bytes)
        val layout = result.layout
        val crc = Mp3Cutter.crc16(music, layout.frameOffsets.first(), layout.frameEnds.last())
        assertEquals(crc, music.getShort(lame + 32).toInt() and 0xFFFF)
        // Played: all but the silent frame, the decoder's 529 samples and the padding after them.
        val played = result.layout.frameCount * 1152L - 1152 - TestMp3.END_PADDING
        assertEquals(played * 1000 / 44_100, result.length.durationMs)
    }

    @Test
    fun ordinaryBitratesAreCutWithoutAnExtraFrame() {
        val song = frames(at128kbps, 400)
        val startFrame = TestMp3.framesFor(3000)
        val result = cut(song, 3000, null)
        val kept = song.copyOfRange(startFrame * at128kbps.frameBytes, song.size)
        assertArrayEquals(kept, result.bytes)
    }

    @Test
    fun countsTheEncoderDelayWhereItIsLongerThanAFrame() {
        // 8 kHz: 576 samples of delay and the decoder's 529 are 138 ms, two of the 72 ms frames.
        val header = headerOf(0xFF, 0xE3, 0x48, 0xC0)
        val infoBytes = Mp3FrameHeader.parse(ByteBuffer.wrap(header), 0)!!.frameBytes
        val stereoInfo = TestMp3.infoFrame(200)
        val frame = ByteArray(infoBytes).also {
            header.copyInto(it)
            stereoInfo.copyInto(it, 13, 36, 36 + 156)
        }
        val result = cut(frame + frames(at8kbps8kHz, 200), 0, 5000)
        // Nearest to 5 s: 71 frames, less those 1105 samples.
        assertEquals(71, result.layout.frameCount)
        assertEquals((71 * 576 - 1105) / 8L, result.length.durationMs)
    }
}
