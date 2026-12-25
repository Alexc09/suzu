package dev.musicplayer.music_player.songfile

import android.media.MediaFormat
import android.net.Uri
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowMediaExtractor
import org.robolectric.shadows.util.DataSource

/** Made-up songs with more than 16 bits, as a save reads them. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class HiResSongTest {
    @get:Rule val folder = TemporaryFolder()

    /** Whole numbers of 24 bits, over more than one piece, with both ends of the scale. */
    private val numbers = IntArray(2 * 9_001) { (it * 7_919_317) shr 8 }.also {
        it[0] = -8_388_608
        it[1] = 8_388_607
    }
    private val samples = FloatArray(numbers.size) { numbers[it] / 8_388_608f }

    @Before
    fun setUp() = DataSource.setFileDescriptorTransform { _, _ -> SONG }

    @After
    fun tearDown() = ShadowMediaExtractor.reset()

    private fun chunk(name: String, content: ByteArray, declared: Int = content.size) =
        ByteBuffer.allocate(8 + content.size + content.size % 2).order(ByteOrder.LITTLE_ENDIAN)
            .put(name.toByteArray()).putInt(declared).put(content).array()

    private fun fmt(format: Int, bits: Int, usedBits: Int? = null): ByteArray {
        val fmt = ByteBuffer.allocate(if (usedBits == null) 16 else 40).order(ByteOrder.LITTLE_ENDIAN)
        fmt.putShort((if (usedBits == null) format else 0xFFFE).toShort()).putShort(2).putInt(96_000).putInt(96_000 * 2 * bits / 8)
            .putShort((2 * bits / 8).toShort()).putShort(bits.toShort())
        if (usedBits != null) fmt.putShort(22).putShort(usedBits.toShort()).putInt(3).putShort(format.toShort())
        return fmt.array()
    }

    private fun sound(bits: Int, put: ByteBuffer.(Int) -> Unit) =
        ByteBuffer.allocate(numbers.size * bits / 8).order(ByteOrder.LITTLE_ENDIAN).apply { numbers.forEach { put(it) } }.array()

    private val sound24 = sound(24) { putShort(it.toShort()).put((it shr 16).toByte()) }
    private val sound32 = sound(32) { putInt(it shl 8) }
    private val soundFloat = sound(32) { putFloat(it / 8_388_608f) }

    private fun fileOf(name: String, content: ByteArray) = File(folder.root, name).apply { writeBytes(content) }

    /** With a chunk of an odd size in front, as real files have them. */
    private fun wav(fmt: ByteArray, sound: ByteArray, declared: Int = sound.size) =
        fileOf("song.wav", chunk("RIFF", "WAVE".toByteArray() + chunk("odd ", ByteArray(3)) + chunk("fmt ", fmt) + chunk("data", sound, declared)))

    private fun <T> withChannel(file: File, use: (HiResWav?) -> T) = RandomAccessFile(file, "r").use { use(HiResWav.of(it.channel)) }

    private class Read(val realBits: Int, val declaredFrames: Long, val samples: FloatArray)

    private fun read(file: File): Read? = withChannel(file) { wav ->
        val all = ArrayList<Float>()
        var frames = -1L
        wav?.read({ frames = it.frames }) { piece -> all += piece.samples.take(piece.frames * piece.channels) }
        wav?.let { Read(it.realBits, frames, all.toFloatArray()) }
    }

    @Test
    fun `every sample of a wav of 24 or 32 bits or floats comes as it is`() {
        val files = listOf(
            Triple(fmt(1, 24), sound24, 24), Triple(fmt(1, 32), sound32, 32), Triple(fmt(3, 32), soundFloat, 24),
            Triple(fmt(1, 24, 24), sound24, 24), Triple(fmt(1, 32, 24), sound32, 24), Triple(fmt(3, 32, 32), soundFloat, 24),
        )
        for ((fmt, sound, realBits) in files) {
            val read = checkNotNull(read(wav(fmt, sound)))
            assertEquals(realBits, read.realBits)
            assertEquals(9_001L, read.declaredFrames)
            assertArrayEquals(samples, read.samples, 0f)
        }
    }

    @Test
    fun `a wav of 16 real bits or of another kind is left to Android`() {
        val files = listOf(fmt(1, 16), fmt(1, 8), fmt(1, 32, 16), fmt(3, 64), fmt(2, 24), ByteArray(4))
        for (fmt in files) assertNull(read(wav(fmt, sound32)))
        assertNull(read(fileOf("short.wav", chunk("RIFF", "WAVE".toByteArray()))))
    }

    @Test
    fun `a wav that is cut off says so, and one of unknown length goes to its end`() {
        val cutOff = checkNotNull(read(wav(fmt(1, 24), sound24.copyOf(12_000), declared = sound24.size)))
        assertEquals(9_001L, cutOff.declaredFrames)
        assertArrayEquals(samples.copyOf(4_000), cutOff.samples, 0f)
        val unknown = checkNotNull(read(wav(fmt(1, 24), sound24, declared = -1)))
        assertEquals(9_001L, unknown.declaredFrames)
        assertArrayEquals(samples, unknown.samples, 0f)
    }

    /** A FLAC's start with [bits] bits, stereo at 96 kHz. */
    private fun flacStart(bits: Int): ByteArray = ByteBuffer.allocate(60).put("fLaC".toByteArray()).putInt(34).putShort(4_096).putShort(4_096)
        .put(ByteArray(6)).putLong((96_000L shl 44) or (1L shl 41) or ((bits - 1L) shl 36) or 9_001L).array()

    private fun bitsOfFlac(content: ByteArray) = RandomAccessFile(fileOf("song.flac", content), "r").use { HiResFlac.bitsOf(it.channel) }

    @Test
    fun `a flac says its bits, also behind id3 tags`() {
        for (bits in listOf(8, 16, 20, 24, 32)) assertEquals(bits, bitsOfFlac(flacStart(bits)))
        val tag = "ID3".toByteArray() + byteArrayOf(4, 0, 0, 0, 0, 1, 2) + ByteArray(130)
        assertEquals(24, bitsOfFlac(tag + tag + flacStart(24)))
        assertNull(bitsOfFlac(flacStart(24).copyOf(30)))
        assertNull(bitsOfFlac(ByteArray(60)))
    }

    /** The song as the phone's reader sees it: a sound of 16 bits. */
    private fun <T> withSong(file: File, use: (OpenSong) -> T): T {
        ShadowMediaExtractor.reset()
        setUp()
        val format = MediaFormat.createAudioFormat("audio/raw", 96_000, 2).apply { setLong(MediaFormat.KEY_DURATION, 1_000) }
        ShadowMediaExtractor.addTrack(DataSource.toDataSource(SONG), format, ByteArray(400))
        return AndroidSongs(RuntimeEnvironment.getApplication()).open(Uri.fromFile(file)).use(use)
    }

    private fun framesOf(song: OpenSong, bits: SampleBits): Int {
        var frames = 0
        song.decode(bits, { false }, {}) { frames += it.frames }
        return frames
    }

    @Test
    fun `the header of a song has its real bits`() {
        assertEquals(24, withSong(wav(fmt(1, 24), sound24)) { it.header().realBits })
        assertEquals(16, withSong(wav(fmt(1, 16), sound24)) { it.header().realBits })
        assertEquals(24, withSong(fileOf("song.flac", flacStart(24))) { it.header().realBits })
        assertEquals(16, withSong(fileOf("song.mp3", byteArrayOf(-1, -5) + ByteArray(60))) { it.header().realBits })
    }

    @Test
    fun `a wav is read from its file only when more than 16 bits are asked for`() {
        assertEquals(9_001, withSong(wav(fmt(1, 24), sound24)) { framesOf(it, SampleBits.TWENTY_FOUR) })
        assertEquals("Android's reader", 100, withSong(wav(fmt(1, 24), sound24)) { framesOf(it, SampleBits.SIXTEEN) })
    }

    /** Files as another program writes them. Skipped on a computer without ffmpeg. */
    @Test
    fun `the files of ffmpeg are read right`() {
        assumeTrue("no ffmpeg", hasFfmpeg())
        val input = fileOf("sound.pcm", sound24)
        fun made(name: String, codec: String, vararg more: String) = File(folder.root, name).also {
            run("ffmpeg", "-v", "error", "-y", "-f", "s24le", "-ar", "96000", "-ac", "2", "-i", input.path, "-c:a", codec, *more, it.path)
        }
        for (codec in listOf("pcm_s24le", "pcm_s32le", "pcm_f32le")) {
            assertArrayEquals(codec, samples, checkNotNull(read(made("$codec.wav", codec))).samples, 0f)
        }
        assertNull(read(made("16.wav", "pcm_s16le")))
        for ((format, bits) in listOf("s32" to 24, "s16" to 16)) {
            val flac = made("$format.flac", "flac", "-sample_fmt", format)
            assertEquals(bits, RandomAccessFile(flac, "r").use { HiResFlac.bitsOf(it.channel) })
        }
    }

    private fun hasFfmpeg() = try {
        run("ffmpeg", "-version")
        true
    } catch (e: IOException) {
        false
    }

    private fun run(vararg command: String) {
        val log = File(folder.root, "log.txt")
        val process = ProcessBuilder(*command).redirectInput(File("/dev/null")).redirectErrorStream(true).redirectOutput(log).start()
        assertEquals("${command.toList()}: ${log.readText()}", 0, process.waitFor())
    }

    private companion object {
        const val SONG = "made-up-song"
    }
}
