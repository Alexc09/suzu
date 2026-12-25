package dev.musicplayer.music_player.songfile

import android.net.Uri
import androidx.media3.common.C
import androidx.media3.common.DataReader
import androidx.media3.common.Format
import androidx.media3.common.util.ParsableByteArray
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.FileDataSource
import androidx.media3.extractor.DefaultExtractorInput
import androidx.media3.extractor.Extractor
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.PositionHolder
import androidx.media3.extractor.SeekMap
import androidx.media3.extractor.TrackOutput
import androidx.media3.extractor.mp4.Mp4Extractor
import androidx.media3.extractor.text.SubtitleParser
import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.channels.FileChannel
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
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class M4aFileTest {
    @get:Rule val folder = TemporaryFolder()

    /** AudioSpecificConfig: 5 bits object type, 4 bits rate, 4 bits channels, 3 zeros. */
    private fun headerOf(rate: Int, channels: Int, objectType: Int = 2): ByteArray {
        val rateIndex = listOf(96_000, 88_200, 64_000, 48_000, 44_100, 32_000).indexOf(rate)
        val bits = (objectType shl 11) or (rateIndex shl 7) or (channels shl 3)
        return byteArrayOf((bits shr 8).toByte(), bits.toByte())
    }

    private fun write(work: (FileChannel) -> Unit): File {
        val path = File(folder.root, "new.m4a").apply { delete() }
        RandomAccessFile(path, "rw").use { work(it.channel) }
        return path
    }

    private fun m4aOf(frames: Int, rate: Int, channels: Int, silence: Int) = write { channel ->
        val codec = MadeUpPacketCodec(channels, silence, headerOf(rate, channels))
        PacketEncoder("AAC", rate, channels, M4aFile(channel, rate, channels, 256_000, silence)) { codec }.apply {
            writeAll(soundOf(frames, channels), channels, 4_096)
            finish()
        }
        assertEquals("the place behind the file", channel.size(), channel.position())
    }

    private val song = SongFileSounds.stereoSong(7.0)

    private fun soundOf(frames: Int, channels: Int) = song.copyOf(frames * channels)

    @Test
    fun `the edit list leaves exactly the song, and every packet is whole`() {
        for (rate in listOf(32_000, 44_100, 48_000)) for (channels in 1..2) for (silence in SILENCES) for (frames in LENGTHS) {
            val what = "$frames frames, $rate Hz, $channels channels, $silence in front"
            val m4a = Mp4Boxes(m4aOf(frames, rate, channels, silence).readBytes())
            assertEquals(what, rate, m4a.sampleRateHz)
            assertTrue(what, m4a.lengths.all { it == M4aFile.FRAMES_PER_PACKET })
            assertEquals(what, m4a.lengths.size, m4a.packets.size)
            assertEquals(what, m4a.lengths.sum().toLong(), m4a.mediaLength)
            assertEquals(what, rate, m4a.movieTimescale)
            assertEquals(what, frames.toLong(), m4a.movieLength)
            assertEquals(what, frames.toLong(), m4a.trackLength)
            assertEquals(what, listOf(frames.toLong() to silence.toLong()), m4a.edits)
            // Without it Apple's players leave out 2,112 frames in front, whatever the edit list says (seen with afinfo).
            assertEquals(what, m4a.packets.size, m4a.packetsThatNeedOneBefore)
            val samples = m4a.packets.flatMap { packet -> ByteBuffer.wrap(packet).asShortBuffer().let { s -> List(s.remaining()) { s.get().toInt() } } }
            val heard = samples.subList(silence * channels, (silence + frames) * channels).toIntArray()
            assertArrayEquals(what, roundedOf(soundOf(frames, channels), SampleBits.SIXTEEN), heard)
        }
    }

    @Test
    fun `the player's own reader leaves exactly the song`() {
        for (rate in listOf(32_000, 44_100, 48_000)) for (silence in SILENCES) for (frames in LENGTHS) {
            val what = "$frames frames, $rate Hz, $silence in front"
            val path = m4aOf(frames, rate, 2, silence)
            val format = readByPlayer(path)
            // The reader gives no numbers when there is nothing to leave out.
            val delay = if (format.encoderDelay == Format.NO_VALUE) 0 else format.encoderDelay
            val padding = if (format.encoderPadding == Format.NO_VALUE) 0 else format.encoderPadding
            assertEquals(what, silence, delay)
            assertEquals(what, frames, Mp4Boxes(path.readBytes()).packets.size * M4aFile.FRAMES_PER_PACKET - delay - padding)
            assertEquals("mp4a.40.2", format.codecs)
            assertEquals(rate, format.sampleRate)
            assertEquals(2, format.channelCount)
        }
    }

    @Test
    fun `an encoder that writes something else than was asked is an error`() {
        fun failureOf(header: ByteArray) = assertThrows(SongEncodeException::class.java) {
            write { M4aFile(it, 44_100, 2, 256_000, 0).start(header) }
        }.reason
        assertEquals(Reason.FORMAT_NOT_TAKEN, failureOf(headerOf(48_000, 2)))
        assertEquals(Reason.FORMAT_NOT_TAKEN, failureOf(headerOf(44_100, 1)))
        assertEquals("AAC Main", Reason.FORMAT_NOT_TAKEN, failureOf(headerOf(44_100, 2, objectType = 1)))
        // HE-AAC: 22,050 Hz that a decoder makes 44,100 of.
        assertEquals("HE-AAC", Reason.FORMAT_NOT_TAKEN, failureOf(byteArrayOf(0x2B, 0x92.toByte(), 0x08, 0x00)))
        assertEquals(Reason.ENCODER_FAILED, failureOf(byteArrayOf(0x17, 0x80.toByte())))
    }

    @Test
    fun `a full disk comes out as the disk's own error`() {
        val failure = assertThrows(IOException::class.java) {
            val file = M4aFile(MadeUpFile(room = 30_000), 44_100, 2, 256_000, 0)
            file.start(headerOf(44_100, 2))
            for (i in 0L until 1_000) file.add(ByteBuffer.allocate(700), i * M4aFile.FRAMES_PER_PACKET)
            file.finish(1_000L * M4aFile.FRAMES_PER_PACKET)
        }
        assertEquals("No space left on device", failure.message)
    }

    @Test
    fun `a file that holds something already is refused`() {
        assertThrows(IllegalArgumentException::class.java) {
            write { channel ->
                channel.write(ByteBuffer.allocate(1))
                M4aFile(channel, 44_100, 2, 256_000, 0)
            }
        }
    }

    @Test
    fun `an hour takes only what the muxer keeps of each packet`() {
        val rate = 48_000
        write { channel ->
            val file = M4aFile(channel, rate, 2, 256_000, 1_600)
            file.start(headerOf(rate, 2))
            val packet = ByteBuffer.allocate(PACKET_BYTES)
            var frame = -1_600L
            var frames = 0L
            val growth = heapGrowthInAnHour(rate) { _, given ->
                frames += given
                while (frame < frames) {
                    file.add(packet.apply { clear() }, frame)
                    frame += M4aFile.FRAMES_PER_PACKET
                }
            }
            file.finish(frames)
            println("An M4A of an hour keeps $growth bytes")
            // It grows with the length: the muxer keeps about 44 bytes for each of the 169,000 packets until the end.
            assertTrue("$growth bytes", growth < 9_000_000)
        }
    }

    @Test
    fun `a song of more than three hours is refused, also when nobody knew its length`() {
        val longest = 3L * 3_600 * 48_000
        assertTrue(M4aFile.fits(longest))
        assertFalse(M4aFile.fits(longest + 1))
        write { channel ->
            val file = M4aFile(channel, 48_000, 2, 256_000, 0)
            file.start(headerOf(48_000, 2))
            file.add(ByteBuffer.allocate(PACKET_BYTES), longest - 1)
            val failure = assertThrows(SongEncodeException::class.java) { file.add(ByteBuffer.allocate(PACKET_BYTES), longest) }
            assertEquals(Reason.TOO_BIG, failure.reason)
        }
    }

    /** The format that Media3's player gets for the only track. */
    private fun readByPlayer(path: File): Format {
        var read: Format? = null
        val track = object : TrackOutput {
            override fun format(format: Format) {
                read = format
            }
            override fun sampleData(input: DataReader, length: Int, allowEndOfInput: Boolean, sampleDataPart: Int) =
                input.read(ByteArray(length), 0, length)
            override fun sampleData(data: ParsableByteArray, length: Int, sampleDataPart: Int) = data.skipBytes(length)
            override fun sampleMetadata(timeUs: Long, flags: Int, size: Int, offset: Int, cryptoData: TrackOutput.CryptoData?) = Unit
        }
        val extractor = Mp4Extractor(SubtitleParser.Factory.UNSUPPORTED)
        extractor.init(object : ExtractorOutput {
            override fun track(id: Int, type: Int) = track
            override fun endTracks() = Unit
            override fun seekMap(seekMap: SeekMap) = Unit
        })
        val place = PositionHolder()
        var from = 0L
        while (read == null) {
            val source = FileDataSource()
            val length = source.open(DataSpec(Uri.fromFile(path), from, C.LENGTH_UNSET.toLong()))
            val input = DefaultExtractorInput(source, from, from + length)
            var result = Extractor.RESULT_CONTINUE
            while (read == null && result == Extractor.RESULT_CONTINUE) result = extractor.read(input, place)
            source.close()
            check(read != null || result == Extractor.RESULT_SEEK) { "The player finds no track" }
            from = place.position
        }
        return read!!
    }

    private companion object {
        val SILENCES = listOf(0, 1_024, 1_600, 2_112)
        val LENGTHS = listOf(1, 1_023, 1_024, 1_025, 50_001, 200_003)

        /** As 256 kbps at 48 kHz make them. */
        const val PACKET_BYTES = 683
    }
}
