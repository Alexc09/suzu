package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import dev.musicplayer.music_player.trim.OggLayout
import dev.musicplayer.music_player.trim.TestOgg
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

/** Made-up packets: only their first byte is as in real ones. */
class OpusFileTest {
    private fun headOf(channels: Int) = TestOgg.opusHead().also { it[9] = channels.toByte() }

    /** As Android's encoder gives it: OpusHead, then two more numbers. */
    private fun androidHeadOf(channels: Int): ByteArray {
        val head = headOf(channels)
        return ByteBuffer.allocate(16 + head.size + 2 * 24).order(ByteOrder.nativeOrder())
            .put("AOPUSHDR".toByteArray()).putLong(head.size.toLong()).put(head)
            .put("AOPUSDLY".toByteArray()).putLong(8).putLong(6_500_000)
            .put("AOPUSPRL".toByteArray()).putLong(8).putLong(80_000_000).array()
    }

    private fun encoder(file: FileChannel, channels: Int = 2, header: ByteArray = androidHeadOf(channels), packetAt: (Int) -> ByteArray = TestOgg::opusPacket) =
        PacketEncoder("Opus", TestOgg.RATE, channels, OpusFile(file, channels)) {
            ReplayedPacketCodec(channels, header, TestOgg.PACKET_SAMPLES, packetAt)
        }

    private fun opusOf(frames: Int, channels: Int = 2, header: ByteArray = androidHeadOf(channels), packetAt: (Int) -> ByteArray = TestOgg::opusPacket): ByteArray {
        val file = MadeUpFile()
        encoder(file, channels, header, packetAt).apply { writeAll(FloatArray(frames * channels), channels, 4_096) }.finish()
        assertEquals("the place behind the file", file.size(), file.position())
        assertEquals("written again", 0, file.overwritten)
        return file.bytes
    }

    /** Lengths at which the last packet, its page or both change: 648 frames and the silence fill one packet. */
    private val lengths = listOf(1, 647, 648, 649, 960, 23_688, 23_689, 24_000, 150_005)

    @Test
    fun `the last page's time is exactly where the song ends, and every packet is whole`() {
        for (channels in 1..2) for (frames in lengths) {
            val what = "$frames frames, $channels channels"
            val opus = opusOf(frames, channels)
            val layout = OggLayout.read(ByteBuffer.wrap(opus))
            assertEquals(what, frames.toLong(), layout.playedSamples)
            assertEquals(what, TestOgg.PRE_SKIP, layout.codec.preSkip)
            val pages = TestOgg.pagesOf(opus)
            assertEquals(what, (TestOgg.PRE_SKIP + frames).toLong(), pages.last().granule)
            val packets = TestOgg.packetsOf(pages).drop(2)
            assertEquals("$what: packets", (TestOgg.PRE_SKIP + frames + 959) / 960, packets.size)
            packets.forEachIndexed { i, packet -> assertArrayEquals("$what: packet $i", TestOgg.opusPacket(i), packet) }
        }
    }

    @Test
    fun `the pages follow the rules of Ogg, and the headers have their own`() {
        for (frames in lengths) {
            val pages = TestOgg.pagesOf(opusOf(frames))
            assertEquals("$frames", listOf(2) + List(pages.size - 2) { 0 } + 4, pages.map { it.flags })
            assertEquals("$frames", pages.indices.toList(), pages.map { it.sequence })
            assertEquals("$frames", 1, pages.distinctBy { it.serial }.size)
            assertArrayEquals("$frames", headOf(2), pages[0].body)
            assertEquals("$frames", "OpusTags", String(pages[1].body, 0, 8))
            assertEquals("$frames", listOf(0L, 0L), pages.take(2).map { it.granule })
            val times = listOf(0L) + pages.drop(2).map { it.granule }
            assertTrue("$frames: $times", times.zipWithNext().all { (one, next) -> next - one in 1..24_000 })
        }
    }

    @Test
    fun `packets of the largest size make more pages`() {
        val opus = opusOf(100_000) { index -> TestOgg.opusPacket(index).copyOf(4_000) }
        assertEquals(100_000L, OggLayout.read(ByteBuffer.wrap(opus)).playedSamples)
        assertTrue(TestOgg.pagesOf(opus).drop(2).all { it.body.size <= 15 * 4_000 })
    }

    @Test
    fun `the plain header is taken too`() {
        assertEquals(5_000L, OggLayout.read(ByteBuffer.wrap(opusOf(5_000, header = headOf(2)))).playedSamples)
    }

    @Test
    fun `packets of any time are counted right`() {
        val file = OpusFile(MadeUpFile(), 2).apply { start(headOf(2)) }
        fun framesOf(vararg bytes: Int) =
            file.framesOf(ByteBuffer.wrap(ByteArray(bytes.size + 1) { if (it == 0) 9 else bytes[it - 1].toByte() }).position(1) as ByteBuffer)
        assertEquals(960, framesOf(31 shl 3))
        assertEquals(1_920, framesOf((31 shl 3) or 1, 0))
        assertEquals(120, framesOf(28 shl 3))
        assertEquals(2_880, framesOf((31 shl 3) or 3, 3))
        assertEquals(Reason.ENCODER_FAILED, assertThrows(SongEncodeException::class.java) { framesOf((31 shl 3) or 3, 0) }.reason)
        assertEquals(Reason.ENCODER_FAILED, assertThrows(SongEncodeException::class.java) { framesOf() }.reason)
    }

    @Test
    fun `a wrong header gives a clear error`() {
        val android = androidHeadOf(2)
        val wrong = mapOf(
            "nothing" to ByteArray(0),
            "another codec" to "\u0001vorbis".toByteArray() + ByteArray(30),
            "too short" to headOf(2).copyOf(12),
            "a list without its length" to android.copyOf(12),
            "a list that ends too early" to android.copyOf(20),
            "a list with a length below zero" to android.copyOf().also { it.fill(-1, 8, 16) },
        )
        for ((what, header) in wrong) {
            val failure = assertThrows(what, SongEncodeException::class.java) { opusOf(5_000, header = header) }
            assertEquals(what, Reason.ENCODER_FAILED, failure.reason)
        }
        val failure = assertThrows(SongEncodeException::class.java) { opusOf(5_000, channels = 2, header = androidHeadOf(1)) }
        assertEquals(Reason.FORMAT_NOT_TAKEN, failure.reason)
    }

    @Test
    fun `a full disk comes out as it is`() {
        val failure = assertThrows(IOException::class.java) {
            encoder(MadeUpFile(room = 3_000)).writeAll(FloatArray(200_000), 2, 4_096)
        }
        assertEquals("No space left on device", failure.message)
    }

    @Test
    fun `the memory does not grow with the song`() {
        val encoder = encoder(MadeUpFile(keeps = false)) { index -> TestOgg.opusPacket(index).copyOf(480) }
        val growth = heapGrowthInAnHour(TestOgg.RATE) { samples, frames -> encoder.write(samples, frames) }
        encoder.finish()
        assertTrue("$growth bytes", growth < 1_000_000)
    }
}
