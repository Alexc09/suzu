package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.io.IOException
import java.nio.ByteBuffer
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class PacketEncoderTest {
    private lateinit var codec: MadeUpPacketCodec

    /** Plays the packets as a player does: only what lies in the song. */
    private class HeardPackets(private val channels: Int, private val silenceInFront: Int, private val room: Int = Int.MAX_VALUE) : PacketFile {
        private val sound = ArrayList<Int>()
        val starts = ArrayList<Long>()
        val headers = ArrayList<List<Byte>>()
        var finishedFrames: Long? = null
            private set

        override fun start(header: ByteArray) = silenceInFront.also { headers += header.toList() }
        override fun framesOf(packet: ByteBuffer) = MadeUpPacketCodec.PACKET_FRAMES

        override fun add(packet: ByteBuffer, startFrame: Long) {
            if (starts.size == room) throw IOException("No space left on device")
            starts += startFrame
            while (packet.hasRemaining()) sound += packet.getShort().toInt()
        }

        override fun finish(songFrames: Long) {
            assertEquals(null, finishedFrames)
            finishedFrames = songFrames
        }

        fun heard() = sound.subList(silenceInFront * channels, (silenceInFront + finishedFrames!!.toInt()) * channels).toIntArray()
    }

    private fun encoder(
        file: PacketFile, channels: Int = 2, silence: Int = 1_024, fault: PacketFault = PacketFault.NONE, keepsEnd: Boolean = false,
    ): PacketEncoder {
        codec = MadeUpPacketCodec(channels, silence, HEADER, fault, keepsEnd)
        return PacketEncoder("made-up", 44_100, channels, file, { codec.nowNs }) { codec }
    }

    private fun soundOf(frames: Int, channels: Int) = SongFileSounds.stereoSong(1.0).copyOf(frames * channels)

    @Test
    fun `every sample is heard at its place, for all lengths, silences and encoders`() {
        for (channels in 1..2) for (silence in listOf(0, 1_024, 1_600, 2_112)) for (keepsEnd in listOf(false, true)) {
            for (frames in listOf(1, 1_023, 1_024, 1_025, 20_001)) {
                val what = "$frames frames, $channels channels, $silence in front, keeps end: $keepsEnd"
                val sound = soundOf(frames, channels)
                val file = HeardPackets(channels, silence)
                encoder(file, channels, silence, keepsEnd = keepsEnd).apply { writeAll(sound, channels, 777) }.finish()
                assertEquals(what, frames.toLong(), file.finishedFrames)
                assertArrayEquals(what, roundedOf(sound, SampleBits.SIXTEEN), file.heard())
                assertEquals(what, file.starts.indices.map { it * 1_024L - silence }, file.starts)
                assertTrue("$what: a packet after the song", file.starts.last() < frames)
                assertEquals(what, listOf(HEADER.toList()), file.headers)
                assertEquals(what, 1, codec.closed)
            }
        }
    }

    @Test
    fun `an encoder that fails in any way gives a clear error, and is freed once`() {
        for (fault in PacketFault.entries - PacketFault.NONE) {
            val file = HeardPackets(2, 1_024)
            val encoder = encoder(file, fault = fault)
            val failure = assertThrows("$fault", SongEncodeException::class.java) {
                encoder.writeAll(soundOf(20_000, 2), 2, 1_000)
                encoder.finish()
            }
            assertEquals("$fault: ${failure.message}", Reason.ENCODER_FAILED, failure.reason)
            encoder.close()
            assertEquals("$fault", 1, codec.closed)
            assertEquals("$fault", null, file.finishedFrames)
        }
    }

    @Test
    fun `a phone that freezes the app for a minute, again and again, is not an encoder that hangs`() {
        val sound = soundOf(20_001, 2)
        val file = HeardPackets(2, 1_024)
        val codec = MadeUpPacketCodec(2, 1_024, HEADER, isFrozenAtTimes = true)
        PacketEncoder("made-up", 44_100, 2, file, { codec.nowNs }) { codec }.apply { writeAll(sound, 2, 777) }.finish()
        assertTrue("${codec.nowNs}", codec.nowNs > 120_000_000_000)
        assertArrayEquals(roundedOf(sound, SampleBits.SIXTEEN), file.heard())
    }

    @Test
    fun `without sound there is no file`() {
        assertThrows(SongEncodeException::class.java) { encoder(HeardPackets(2, 0)).finish() }
        assertEquals(1, codec.closed)
    }

    @Test
    fun `a full disk comes out as it is, and the encoder is freed`() {
        val encoder = encoder(HeardPackets(2, 0, room = 5))
        val failure = assertThrows(IOException::class.java) { encoder.writeAll(soundOf(20_000, 2), 2, 1_000) }
        assertEquals("No space left on device", failure.message)
        assertEquals(1, codec.closed)
        assertThrows(IllegalStateException::class.java) { encoder.write(FloatArray(2), 1) }
    }

    private companion object {
        val HEADER = byteArrayOf(1, 2)
    }
}
