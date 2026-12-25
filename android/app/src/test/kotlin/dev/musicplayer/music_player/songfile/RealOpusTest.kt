package dev.musicplayer.music_player.songfile

import android.net.Uri
import androidx.media3.common.C
import androidx.media3.common.DataReader
import androidx.media3.common.Format
import androidx.media3.common.util.ParsableByteArray
import androidx.media3.container.OpusUtil
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.FileDataSource
import androidx.media3.extractor.DefaultExtractorInput
import androidx.media3.extractor.Extractor
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.PositionHolder
import androidx.media3.extractor.SeekMap
import androidx.media3.extractor.TrackOutput
import androidx.media3.extractor.metadata.flac.PictureFrame
import androidx.media3.extractor.ogg.OggExtractor
import dev.musicplayer.music_player.trim.TestOgg
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * Real Opus packets, of made-up sound: ffmpeg's libopus makes them, [OpusFile] writes them, and ffmpeg and Media3 read
 * the file. Skipped on a computer without ffmpeg.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class RealOpusTest {
    @get:Rule val folder = TemporaryFolder()

    @Before
    fun onlyWithFfmpeg() = assumeTrue("no ffmpeg with libopus", canEncodeOpus())

    private fun canEncodeOpus() = try {
        String(run("ffmpeg", "-v", "error", "-encoders")).contains("libopus")
    } catch (e: IOException) {
        false
    }

    private fun run(vararg command: String): ByteArray {
        val errors = File(folder.root, "errors.txt")
        val process = ProcessBuilder(*command).redirectInput(File("/dev/null")).redirectError(errors).start()
        val output = process.inputStream.use { it.readBytes() }
        assertEquals("${command.toList()}: ${errors.readText()}", 0, process.waitFor())
        assertEquals("${command.toList()}", "", errors.readText())
        return output
    }

    /** ffmpeg's own Opus file of [sound] and enough silence for all packets that [PacketEncoder] asks for. */
    private fun byFfmpeg(sound: FloatArray, channels: Int): ByteArray {
        val samples = roundedOf(sound.copyOf(sound.size + SILENCE_BEHIND * channels), SampleBits.SIXTEEN)
        val pcm = ByteBuffer.allocate(samples.size * Short.SIZE_BYTES).order(ByteOrder.LITTLE_ENDIAN)
        for (sample in samples) pcm.putShort(sample.toShort())
        val input = File(folder.root, "sound.pcm").apply { writeBytes(pcm.array()) }
        val output = File(folder.root, "ffmpeg.opus")
        val kbps = if (channels == 1) 96 else 192
        run(
            "ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", "$RATE", "-ac", "$channels", "-i", input.path,
            "-c:a", "libopus", "-b:a", "${kbps}k", output.path,
        )
        return output.readBytes()
    }

    /** As the app saves it, but with the packets of [ffmpegs]. */
    private fun byTheApp(ffmpegs: ByteArray, sound: FloatArray, channels: Int): File {
        val packets = TestOgg.packetsOf(TestOgg.pagesOf(ffmpegs))
        val file = File(folder.root, "app.opus").apply { delete() }
        RandomAccessFile(file, "rw").use { out ->
            PacketEncoder("Opus", RATE, channels, OpusFile(out.channel, channels)) {
                ReplayedPacketCodec(channels, packets[0], TestOgg.PACKET_SAMPLES) { packets[OGG_HEADERS + it] }
            }.apply { writeAll(sound, channels, 4_096) }.finish()
        }
        return file
    }

    /** As floats: ffmpeg rounds the last samples of a packet to 16 bits in another way when the packet is cut. */
    private fun decoded(file: File): FloatArray {
        val pcm = ByteBuffer.wrap(run("ffmpeg", "-v", "error", "-i", file.path, "-map", "0:a", "-f", "f32le", "-")).order(ByteOrder.LITTLE_ENDIAN)
        return FloatArray(pcm.remaining() / Float.SIZE_BYTES).also { pcm.asFloatBuffer().get(it) }
    }

    private fun decoded(bytes: ByteArray) = decoded(File(folder.root, "decoded.opus").apply { writeBytes(bytes) })

    @Test
    fun `every sample is heard as in ffmpeg's own file, and none is behind the song`() {
        for (channels in 1..2) for (frames in listOf(1, 647, 648, 649, 24_000, 200_003)) {
            val sound = SongFileSounds.stereoSong(5.0).copyOf(frames * channels)
            val ffmpegs = byFfmpeg(sound, channels)
            val heard = decoded(byTheApp(ffmpegs, sound, channels))
            assertEquals("$frames frames, $channels channels", frames, heard.size / channels)
            assertArrayEquals("$frames frames, $channels channels", decoded(ffmpegs).copyOf(heard.size), heard, 0f)
        }
    }

    @Test
    fun `the sound is at its place`() {
        for (channels in 1..2) {
            val sound = EncoderSilence.testSound(channels)
            val heard = decoded(byTheApp(byFfmpeg(sound, channels), sound, channels))
            assertEquals("$channels channels", 0, EncoderSilence.framesInFront(roundedOf(heard, SampleBits.SIXTEEN).map(Int::toShort).toShortArray(), channels))
        }
    }

    /** Media3 leaves out the silence in front, but not the rest of the last packet: that must be short, and silent. */
    @Test
    fun `the app's player hears the song and less than a packet behind it`() {
        for (channels in 1..2) for (frames in listOf(1, 648, 649, 200_003)) {
            val what = "$frames frames, $channels channels"
            val sound = SongFileSounds.stereoSong(5.0).copyOf(frames * channels)
            val ffmpegs = byFfmpeg(sound, channels)
            val read = Media3Reading(byTheApp(ffmpegs, sound, channels))
            val silenceInFront = preSkipOf(read.format)
            val behind = read.frames - silenceInFront - frames
            assertEquals(what, TestOgg.PRE_SKIP, silenceInFront)
            assertTrue("$what: $behind frames behind the song", behind in 0 until TestOgg.PACKET_SAMPLES)
            assertEquals(what, (silenceInFront + frames) * C.MICROS_PER_SECOND / RATE, read.lengthUs)
        }
    }

    @Test
    fun `a cover on many pages is found, and the sound stays`() {
        val sound = SongFileSounds.stereoSong(5.0)
        val song = byTheApp(byFfmpeg(sound, 2), sound, 2)
        val before = decoded(song)
        // Not made smaller, so that it needs many pages.
        val cover = run("ffmpeg", "-v", "error", "-f", "lavfi", "-i", "testsrc=s=300x200", "-frames:v", "1", "-f", "image2pipe", "-c:v", "png", "-compression_level", "0", "-")
        val tags = TaggedOpus.tagsPacket("TITLE=Größer 新しい", TaggedOpus.coverText(cover, "image/png"))
        assertTrue("${tags.size} bytes", tags.size > 100_000)
        song.writeBytes(TaggedOpus.withTags(song.readBytes(), tags))
        assertArrayEquals(before, decoded(song), 0f)
        val streams = String(run("ffprobe", "-v", "error", "-show_entries", "stream=codec_name,width,height:stream_tags=title", "-of", "csv", song.path))
        assertTrue(streams, "stream,opus,Größer 新しい" in streams)
        assertTrue(streams, "stream,png,300,200" in streams)
        val metadata = checkNotNull(Media3Reading(song).format.metadata)
        val picture = (0 until metadata.length()).map(metadata::get).filterIsInstance<PictureFrame>().single()
        assertArrayEquals(cover, picture.pictureData)
    }

    private fun preSkipOf(format: Format) = OpusUtil.getPreSkipSamples(format.initializationData.first())

    /** What Media3's own reader finds in [file]. */
    private class Media3Reading(private val file: File) {
        lateinit var format: Format
            private set
        var frames = 0
            private set
        var lengthUs = C.TIME_UNSET
            private set
        private val packet = ByteArrayOutputStream()

        private val track = object : TrackOutput {
            override fun format(format: Format) {
                this@Media3Reading.format = format
            }
            override fun sampleData(input: DataReader, length: Int, allowEndOfInput: Boolean, sampleDataPart: Int) = error("Not used for Ogg")
            override fun sampleData(data: ParsableByteArray, length: Int, sampleDataPart: Int) =
                packet.write(ByteArray(length).also { data.readBytes(it, 0, length) })
            override fun sampleMetadata(timeUs: Long, flags: Int, size: Int, offset: Int, cryptoData: TrackOutput.CryptoData?) {
                assertEquals(size, packet.size())
                frames += OpusUtil.parsePacketAudioSampleCount(ByteBuffer.wrap(packet.toByteArray()))
                packet.reset()
            }
        }

        init {
            val extractor = OggExtractor()
            extractor.init(object : ExtractorOutput {
                override fun track(id: Int, type: Int) = track
                override fun endTracks() = Unit
                override fun seekMap(seekMap: SeekMap) {
                    lengthUs = seekMap.durationUs
                }
            })
            val place = PositionHolder()
            var result = Extractor.RESULT_SEEK
            while (result == Extractor.RESULT_SEEK) {
                val source = FileDataSource()
                val length = source.open(DataSpec(Uri.fromFile(file), place.position, C.LENGTH_UNSET.toLong()))
                val input = DefaultExtractorInput(source, place.position, place.position + length)
                do result = extractor.read(input, place) while (result == Extractor.RESULT_CONTINUE)
                source.close()
            }
        }
    }

    private companion object {
        const val RATE = TestOgg.RATE
        const val OGG_HEADERS = 2
        const val SILENCE_BEHIND = 12_000
    }
}
