package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import dev.musicplayer.music_player.sound.EffectTargets
import dev.musicplayer.music_player.trim.FlacLayout
import java.io.IOException
import java.nio.ByteBuffer
import java.util.concurrent.CancellationException
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class FlacEncoderTest {
    private lateinit var codec: MadeUpFlacCodec

    private fun encoder(
        file: MadeUpFile,
        channels: Int = 2,
        rate: Int = 44_100,
        bits: SampleBits = SampleBits.SIXTEEN,
        fault: CodecFault = CodecFault.NONE,
        inputBytes: Int = 1152 * 2 * 4,
    ) = FlacEncoder(
        file, rate, channels, bits,
        { openedRate, openedChannels, openedBits -> MadeUpFlacCodec(openedRate, openedChannels, openedBits, fault, inputBytes).also { codec = it } },
        nanoTime = { codec.nowNs },
    )

    private fun soundOf(frames: Int, channels: Int) = SongFileSounds.stereoSong(1.0).copyOf(frames * channels)

    @Test
    fun `the header and every sample are right, in all formats and pieces`() {
        for (rate in listOf(44_100, 48_000, 96_000)) for (channels in 1..2) for (bits in SampleBits.entries) for (piece in listOf(1, 333, 4_096, 9_001)) {
            val sound = soundOf(9_001, channels)
            val file = MadeUpFile()
            encoder(file, channels, rate, bits).apply { writeAll(sound, channels, piece) }.finish()
            val flac = file.bytes
            // The app's own reader checks every frame and that the length fits.
            val layout = FlacLayout.read(ByteBuffer.wrap(flac))
            assertEquals(9_001L, layout.sampleCount)
            val info = ByteBuffer.allocate(42).put("fLaC".toByteArray()).putInt((0x80 shl 24) or 34)
                .putShort(4_096).putShort(4_096).put(ByteArray(6))
                .putLong((rate.toLong() shl 44) or ((channels - 1L) shl 41) or ((bits.count - 1L) shl 36) or 9_001)
            assertArrayEquals(info.array(), flac.copyOf(42))
            assertArrayEquals(roundedOf(sound, bits), MadeUpFlacCodec.samplesOf(flac, channels, bits))
            assertEquals(1, codec.closed)
        }
    }

    @Test
    fun `lengths around the encoder's block come out exactly`() {
        for (frames in listOf(1, 1_151, 1_152, 1_153, 4_095, 4_096, 4_097, 8_192, 8_193)) {
            val file = MadeUpFile()
            encoder(file).apply { write(soundOf(frames, 2), frames) }.finish()
            assertEquals(frames.toLong(), FlacLayout.read(ByteBuffer.wrap(file.bytes)).metadata.declaredSamples)
        }
    }

    @Test
    fun `the encoder gets small pieces with their times, however big its buffer is`() {
        encoder(MadeUpFile(), rate = 48_000, inputBytes = 100_000).apply { write(soundOf(3_000, 2), 3_000) }.finish()
        assertEquals(listOf(0L, 24_000L, 48_000L, 62_500L), codec.inputTimesUs)
        encoder(MadeUpFile(), rate = 48_000, inputBytes = 400).apply { write(soundOf(250, 2), 250) }.finish()
        assertEquals(4, codec.inputTimesUs.size)
    }

    @Test
    fun `an encoder that fails in any way gives a clear error, and is freed`() {
        val reasons = mapOf(
            CodecFault.HANGS to Reason.ENCODER_FAILED,
            CodecFault.REPEATS_HEADER_FOREVER to Reason.ENCODER_FAILED,
            CodecFault.NEVER_ENDS to Reason.ENCODER_FAILED,
            CodecFault.ENDS_EARLY to Reason.ENCODER_FAILED,
            CodecFault.NO_HEADER to Reason.ENCODER_FAILED,
            CodecFault.WRONG_BITS to Reason.FORMAT_NOT_TAKEN,
            CodecFault.KEEPS_LAST_FRAME to Reason.ENCODER_FAILED,
            CodecFault.SKIPS_A_FRAME to Reason.ENCODER_FAILED,
            CodecFault.NOT_A_FRAME to Reason.ENCODER_FAILED,
        )
        assertEquals(CodecFault.entries - CodecFault.NONE, reasons.keys.toList())
        for ((fault, reason) in reasons) {
            val file = MadeUpFile()
            val encoder = encoder(file, fault = fault)
            val failure = assertThrows("$fault", SongEncodeException::class.java) {
                encoder.writeAll(soundOf(20_000, 2), 2, 1_000)
                encoder.finish()
            }
            assertEquals("$fault: ${failure.message}", reason, failure.reason)
            encoder.close()
            assertEquals("$fault", 1, codec.closed)
            assertTrue("$fault", file.bytes.take(42).all { it.toInt() == 0 })
        }
    }

    @Test
    fun `a missing encoder's error comes out`() {
        val missing = SongEncodeException(Reason.NO_ENCODER, "none")
        val failure = assertThrows(SongEncodeException::class.java) {
            FlacEncoder(MadeUpFile(), 44_100, 2, SampleBits.SIXTEEN, { _, _, _ -> throw missing }, { 0 })
        }
        assertEquals(missing, failure)
    }

    @Test
    fun `a full disk comes out as it is, and the encoder is freed`() {
        val encoder = encoder(MadeUpFile(room = 30_000))
        val failure = assertThrows(IOException::class.java) { encoder.writeAll(soundOf(20_000, 2), 2, 1_000) }
        assertEquals("No space left on device", failure.message)
        assertEquals(1, codec.closed)
        assertThrows(IllegalStateException::class.java) { encoder.write(FloatArray(2), 1) }
    }

    @Test
    fun `without sound there is no file`() {
        assertThrows(SongEncodeException::class.java) { encoder(MadeUpFile()).finish() }
        assertEquals(1, codec.closed)
    }

    @Test
    fun `an hour does not grow the memory`() {
        val file = MadeUpFile(keeps = false)
        val encoder = encoder(file, rate = 8_000)
        val growth = heapGrowthInAnHour(8_000) { samples, frames ->
            encoder.write(samples, frames)
            codec.inputTimesUs.clear()
        }
        encoder.finish()
        assertTrue(file.size() > 3_600L * 8_000 * 4)
        assertTrue("$growth bytes", growth < 2_000_000)
    }

    @Test
    fun `the pipeline writes through it, and a cancel in the middle leaves a half file and no open encoder`() {
        val song = SongFileSounds.stereoSong(2.0)
        val file = MadeUpFile()
        val whole = SongEncoderSink { rate, channels -> encoder(file, channels, rate) }
        val written = whole.use { pipeline().run(SongFileSounds.songOf(song), it); it.finish() }
        assertEquals(song.size / 2L, written)
        assertEquals(written, FlacLayout.read(ByteBuffer.wrap(file.bytes)).sampleCount)

        val half = MadeUpFile()
        var asked = 0
        val sink = SongEncoderSink { rate, channels -> encoder(half, channels, rate) }
        assertThrows(CancellationException::class.java) {
            sink.use { pipeline().run(SongFileSounds.songOf(song), it, isCancelled = { ++asked > 10 }) }
        }
        assertEquals(1, codec.closed)
        assertTrue(half.size() > 42 && half.size() < file.size())
        assertTrue(half.bytes.take(42).all { it.toInt() == 0 })
    }

    private fun pipeline() = SongFilePipeline(SongFileSound(EffectTargets(), PlaybackParameters.DEFAULT, bpm = null)) { EchoEngine() }
}
