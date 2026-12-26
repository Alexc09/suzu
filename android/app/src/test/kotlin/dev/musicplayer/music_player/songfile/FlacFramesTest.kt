package dev.musicplayer.music_player.songfile

import android.media.MediaFormat
import android.net.Uri
import dev.musicplayer.music_player.analysis.OnlySixteenBitsException
import dev.musicplayer.music_player.analysis.SayingMediaCodec
import dev.musicplayer.music_player.trim.FlacLayout
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.shadows.MediaCodecInfoBuilder
import org.robolectric.shadows.ShadowMediaCodec
import org.robolectric.shadows.ShadowMediaCodecList
import org.robolectric.shadows.ShadowMediaExtractor
import org.robolectric.shadows.util.DataSource

private fun tones(name: String) = FlacFramesTest::class.java.getResourceAsStream("/trim/tones-$name.flac")!!.use { it.readBytes() }

/** Real FLAC files of made-up tones, frame by frame. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class FlacFramesTest {
    @get:Rule val folder = TemporaryFolder()

    private class Packet(val timeUs: Long, val bytes: ByteArray)

    private fun <T> withFrames(content: ByteArray, bufferBytes: Int? = null, use: (FlacFrames, ByteBuffer) -> T): T {
        val file = File(folder.root, "song.flac").apply { writeBytes(content) }
        return RandomAccessFile(file, "r").use { opened ->
            FlacFrames(opened.channel).use {
                use(it, ByteBuffer.allocateDirect(bufferBytes ?: it.format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE)))
            }
        }
    }

    private fun packetsOf(content: ByteArray): List<Packet> = withFrames(content) { frames, buffer ->
        generateSequence {
            val size = frames.next(buffer)
            if (size < 0) null else Packet(frames.timeUs, ByteArray(size).also { buffer.position(0); buffer.get(it) })
        }.toList().also { assertTrue("the end stays the end", frames.next(buffer) < 0) }
    }

    @Test
    fun `every frame comes whole, in order and with its time`() {
        for (name in listOf("24-bit", "best", "fast", "12-in-16-bit")) {
            val song = tones(name)
            val layout = FlacLayout.read(ByteBuffer.wrap(song))
            val packets = packetsOf(song)
            assertEquals(name, layout.frameCount, packets.size)
            packets.forEachIndexed { i, packet ->
                assertArrayEquals("$name $i", song.copyOfRange(layout.frameEdges[i], layout.frameEdges[i + 1]), packet.bytes)
                assertEquals("$name $i", layout.sampleEdges[i] * 1_000_000 / layout.metadata.sampleRate, packet.timeUs)
            }
        }
    }

    @Test
    fun `the decoder gets the mark and the streaminfo block as the file's last block`() {
        val song = tones("24-bit")
        val metadata = FlacLayout.read(ByteBuffer.wrap(song)).metadata
        withFrames(song) { frames, _ ->
            assertEquals("audio/flac", frames.format.getString(MediaFormat.KEY_MIME))
            assertEquals(metadata.sampleRate, frames.format.getInteger(MediaFormat.KEY_SAMPLE_RATE))
            val start = checkNotNull(frames.format.getByteBuffer("csd-0")).let { ByteArray(it.remaining()).also(it::get) }
            assertArrayEquals(song.copyOf(42).also { it[4] = 0x80.toByte() }, start)
        }
    }

    @Test
    fun `tags in front change nothing, and a small one behind stays with the last frame`() {
        val song = tones("24-bit")
        val packets = packetsOf(song)
        val inFront = "ID3".toByteArray() + byteArrayOf(4, 0, 0, 0, 0, 1, 2) + ByteArray(130)
        val behind = "TAG".toByteArray() + ByteArray(125)
        val tagged = packetsOf(inFront + song + behind)
        assertEquals(packets.map { it.timeUs }, tagged.map { it.timeUs })
        assertArrayEquals(packets.last().bytes + behind, tagged.last().bytes)
    }

    @Test
    fun `other bytes instead of frames are an error and are not collected`() {
        val song = tones("24-bit")
        val start = song.copyOf(FlacLayout.read(ByteBuffer.wrap(song)).frameEdges[2])
        val error = assertThrows(IOException::class.java) { packetsOf(start + ByteArray(8_000_000)) }
        assertEquals("A frame is longer than FLAC frames of this song can be", error.message)
    }

    @Test
    fun `a frame that the decoder has no room for, a file that ends too early and one that is no flac are errors`() {
        val song = tones("24-bit")
        assertThrows(IOException::class.java) { withFrames(song, bufferBytes = 100) { frames, buffer -> frames.next(buffer) } }
        assertThrows(IOException::class.java) { packetsOf(song.copyOf(30)) }
        assertThrows(IOException::class.java) { packetsOf(ByteArray(1_000)) }
    }
}

/** A made-up phone like Android 16's emulator: its reader gives 16 bits of a FLAC, its decoder can do more. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [SayingMediaCodec::class])
class FlacOfA16BitReaderTest {
    @get:Rule val folder = TemporaryFolder()

    private val decoded = ByteArrayOutputStream()
    private val sample = 0.3f + 1e-6f

    @Before
    fun setUp() {
        DataSource.setFileDescriptorTransform { _, _ -> SONG }
        val format = MediaFormat.createAudioFormat("audio/raw", 44_100, 2).apply { setLong(MediaFormat.KEY_DURATION, 1_000_000) }
        ShadowMediaExtractor.addTrack(DataSource.toDataSource(SONG), format, ByteArray(400))
    }

    @After
    fun tearDown() {
        ShadowMediaExtractor.reset()
        ShadowMediaCodecList.reset()
    }

    /** It keeps the frames it gets and gives one stereo sample for each. */
    private fun addFlacDecoder() {
        val flac = MediaCodecInfoBuilder.CodecCapabilitiesBuilder.newBuilder()
            .setMediaFormat(MediaFormat.createAudioFormat("audio/flac", 44_100, 2)).build()
        ShadowMediaCodecList.addCodec(MediaCodecInfoBuilder.newBuilder().setName(DECODER).setCapabilities(flac).build())
        val codec = ShadowMediaCodec.CodecConfig.Codec { frame, sound ->
            if (frame.hasRemaining()) {
                decoded.write(ByteArray(frame.remaining()).also(frame::get))
                sound.order(ByteOrder.nativeOrder()).putFloat(sample).putFloat(-sample)
            }
        }
        ShadowMediaCodec.addDecoder(DECODER, ShadowMediaCodec.CodecConfig(100_000, 100, codec))
    }

    private fun decode(content: ByteArray, bits: SampleBits): List<Float> {
        val file = File(folder.root, "song.flac").apply { writeBytes(content) }
        val samples = ArrayList<Float>()
        AndroidSongs(RuntimeEnvironment.getApplication()).open(Uri.fromFile(file)).use { song ->
            var length: DeclaredLength? = null
            song.decode(bits, { false }, { length = it }) { samples += it.samples.take(it.frames * it.channels) }
            assertEquals(DeclaredLength(44_100, isExact = true), length)
        }
        return samples
    }

    @Test
    fun `a 24-bit flac is decoded from the frames in its file`() {
        addFlacDecoder()
        val song = tones("24-bit")
        val edges = FlacLayout.read(ByteBuffer.wrap(song)).frameEdges
        val samples = decode(song, SampleBits.TWENTY_FOUR)
        assertArrayEquals(song.copyOfRange(edges.first(), edges.last()), decoded.toByteArray())
        assertEquals(List(edges.size - 1) { listOf(sample, -sample) }.flatten(), samples)
    }

    @Test
    fun `16 bits come from the reader`() {
        addFlacDecoder()
        assertEquals(200, decode(tones("24-bit"), SampleBits.SIXTEEN).size)
        assertEquals(0, decoded.size())
    }

    @Test
    fun `a phone without such a decoder leaves 16 bits`() {
        val noDecoder = assertThrows(OnlySixteenBitsException::class.java) { decode(tones("24-bit"), SampleBits.TWENTY_FOUR) }
        assertEquals("No decoder for audio/flac gives float", noDecoder.message)
    }

    @Test
    fun `a flac with other bytes between its frames leaves 16 bits`() {
        addFlacDecoder()
        val song = tones("24-bit")
        val broken = song.copyOf(FlacLayout.read(ByteBuffer.wrap(song)).frameEdges[1]) + ByteArray(1_000_000)
        val badFrames = assertThrows(OnlySixteenBitsException::class.java) { decode(broken, SampleBits.TWENTY_FOUR) }
        assertEquals("A frame is longer than FLAC frames of this song can be", badFrames.cause?.message)
    }

    private companion object {
        const val SONG = "made-up-song"
        const val DECODER = "c2.android.flac.decoder"
    }
}
