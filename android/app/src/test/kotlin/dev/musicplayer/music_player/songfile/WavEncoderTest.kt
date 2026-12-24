package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class WavEncoderTest {
    private fun soundOf(frames: Int, channels: Int) = SongFileSounds.stereoSong(1.0).copyOf(frames * channels)

    private fun samplesOf(wav: ByteArray, bits: SampleBits, count: Int) = IntArray(count) { i ->
        var value = 0
        for (b in bits.bytes - 1 downTo 0) value = (value shl 8) or (wav[44 + i * bits.bytes + b].toInt() and 0xFF)
        (value shl (32 - bits.count)) shr (32 - bits.count)
    }

    @Test
    fun `the header and every sample are right, in all formats and pieces`() {
        for (rate in listOf(44_100, 48_000, 96_000)) for (channels in 1..2) for (bits in SampleBits.entries) for (piece in listOf(1, 333, 4_096, 9_001)) {
            val sound = soundOf(9_001, channels)
            val file = MadeUpFile()
            WavEncoder(file, rate, channels, bits).apply { writeAll(sound, channels, piece) }.finish()
            val soundBytes = 9_001 * channels * bits.bytes
            val pad = soundBytes % 2
            val wav = file.bytes
            assertEquals(44 + soundBytes + pad, wav.size)
            val header = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN)
                .put("RIFF".toByteArray()).putInt(wav.size - 8).put("WAVEfmt ".toByteArray()).putInt(16)
                .putShort(1).putShort(channels.toShort()).putInt(rate).putInt(rate * channels * bits.bytes)
                .putShort((channels * bits.bytes).toShort()).putShort(bits.count.toShort())
                .put("data".toByteArray()).putInt(soundBytes)
            assertArrayEquals(header.array(), wav.copyOf(44))
            assertArrayEquals(roundedOf(sound, bits), samplesOf(wav, bits, sound.size))
        }
    }

    @Test
    fun `it starts where the file stands and leaves the position behind the end`() {
        val file = MadeUpFile()
        file.write(ByteBuffer.wrap(byteArrayOf(1, 2, 3)))
        WavEncoder(file, 44_100, 2, SampleBits.SIXTEEN).apply { write(soundOf(10, 2), 10) }.finish()
        assertArrayEquals(byteArrayOf(1, 2, 3), file.bytes.copyOf(3))
        assertEquals("RIFF", String(file.bytes, 3, 4))
        assertEquals(3L + 44 + 40, file.position())
    }

    @Test
    fun `it refuses the frame that makes it bigger than 4 GB, before writing it`() {
        val most = (0xFFFFFFFFL - 36) / 4
        assertTrue(WavEncoder.fits(most, 2, SampleBits.SIXTEEN))
        assertFalse(WavEncoder.fits(most + 1, 2, SampleBits.SIXTEEN))
        // 1 byte is left for an odd size, but not for the byte that makes it even.
        assertFalse(WavEncoder.fits((0xFFFFFFFFL - 36) / 3, 1, SampleBits.TWENTY_FOUR))
        val file = MadeUpFile(keeps = false)
        val encoder = WavEncoder(file, 96_000, 2, SampleBits.TWENTY_FOUR)
        val silence = FloatArray(2 * 4_000_000)
        val pieces = (0xFFFFFFFFL - 36) / 6 / 4_000_000
        repeat(pieces.toInt()) { encoder.write(silence, 4_000_000) }
        val before = file.size()
        val failure = assertThrows(SongEncodeException::class.java) { encoder.write(silence, 4_000_000) }
        assertEquals(Reason.TOO_BIG, failure.reason)
        assertEquals(before, file.size())
    }

    @Test
    fun `a full disk comes out as it is, and a half file is no WAV`() {
        val file = MadeUpFile(room = 10_000)
        val encoder = WavEncoder(file, 44_100, 2, SampleBits.SIXTEEN)
        val failure = assertThrows(IOException::class.java) { encoder.writeAll(soundOf(20_000, 2), 2, 1_000) }
        assertEquals("No space left on device", failure.message)
        encoder.close()
        assertThrows(IllegalStateException::class.java) { encoder.finish() }
        assertTrue(file.bytes.take(44).all { it.toInt() == 0 })
    }

    @Test
    fun `an hour does not grow the memory`() {
        val file = MadeUpFile(keeps = false)
        val encoder = WavEncoder(file, 44_100, 2, SampleBits.SIXTEEN)
        val growth = heapGrowthInAnHour(44_100, encoder::write)
        encoder.finish()
        assertEquals(44 + 3_600L * 44_100 * 4, file.size())
        assertTrue("$growth bytes", growth < 2_000_000)
    }
}
