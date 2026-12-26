package dev.musicplayer.music_player.analysis

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaCrypto
import android.media.MediaFormat
import android.net.Uri
import android.view.Surface
import dev.musicplayer.music_player.sound.FloatDecoderRule
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.sin
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.annotation.RealObject
import org.robolectric.shadows.ShadowMediaCodec
import org.robolectric.shadows.ShadowMediaExtractor
import org.robolectric.shadows.util.DataSource
import org.robolectric.util.reflector.Direct
import org.robolectric.util.reflector.ForType
import org.robolectric.util.reflector.Reflector.reflector

/** A decoder that takes nothing and gives nothing. Its waits take no time. */
@Implements(MediaCodec::class)
class HungMediaCodec : ShadowMediaCodec() {
    @Implementation
    override fun native_dequeueInputBuffer(timeoutUs: Long): Int = MediaCodec.INFO_TRY_AGAIN_LATER

    @Implementation
    override fun native_dequeueOutputBuffer(info: MediaCodec.BufferInfo, timeoutUs: Long): Int = MediaCodec.INFO_TRY_AGAIN_LATER
}

/**
 * A decoder that hands on the bytes it gets, as Robolectric's does, and names what [encodingOf] makes of the encoding it
 * was asked for.
 */
@Implements(MediaCodec::class)
class SayingMediaCodec : ShadowMediaCodec() {
    @Implementation
    override fun getOutputFormat(): MediaFormat = MediaFormat.createAudioFormat("audio/raw", 44_100, 2).apply {
        encodingOf(asked)?.let { setInteger(MediaFormat.KEY_PCM_ENCODING, it) }
    }

    @Implementation
    fun configure(format: MediaFormat, surface: Surface?, crypto: MediaCrypto?, flags: Int) {
        asked = if (format.containsKey(MediaFormat.KEY_PCM_ENCODING)) format.getInteger(MediaFormat.KEY_PCM_ENCODING) else null
        if (failsToStart && asked != null) throw IllegalArgumentException("made up")
        reflector(RealMediaCodec::class.java, codec).configure(format, surface, crypto, flags)
    }

    @RealObject private lateinit var codec: MediaCodec
    private var asked: Int? = null

    @ForType(MediaCodec::class)
    interface RealMediaCodec {
        @Direct
        fun configure(format: MediaFormat, surface: Surface?, crypto: MediaCrypto?, flags: Int)
    }

    companion object {
        var encodingOf: (asked: Int?) -> Int? = { it }
        var failsToStart = false
    }
}

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [SayingMediaCodec::class])
class MediaCodecReaderFloatTest {
    private val lies = ArrayList<String>()
    private var decoder: String? = "a.true.decoder"
    private val decoders = FloatDecoders({ decoder }, FloatDecoderRule::isFalseFloat, { lies.add(it) })
    private val floats = FloatArray(2_000) { 0.3f * sin(it.toFloat()) + 1e-6f }
    private val floatBytes = bytesOf(floats.size * 4) { floats.forEach(::putFloat) }
    private val shortBytes = bytesOf(floats.size * 2) { floats.forEach { putShort((it * 32_768).toInt().toShort()) } }

    private fun bytesOf(count: Int, put: ByteBuffer.() -> Unit) =
        ByteBuffer.allocate(count).order(ByteOrder.nativeOrder()).apply(put).array()

    @After
    fun tearDown() {
        ShadowMediaExtractor.reset()
        SayingMediaCodec.encodingOf = { it }
        SayingMediaCodec.failsToStart = false
    }

    private fun read(sound: ByteArray, floatDecoders: FloatDecoders? = decoders, format: MediaFormat = formatOf("audio/flac")): List<Float> {
        ShadowMediaExtractor.reset()
        ShadowMediaExtractor.addTrack(DataSource.toDataSource(SONG), format, sound)
        val samples = ArrayList<Float>()
        MediaCodecReader(RuntimeEnvironment.getApplication()) { extractor, _ -> extractor.setDataSource(SONG) }
            .read(Uri.EMPTY, floatDecoders = floatDecoders) { chunk -> samples.addAll(chunk.samples.take(chunk.frames * chunk.channels)) }
        return samples
    }

    private fun formatOf(mimeType: String) = MediaFormat.createAudioFormat(mimeType, 44_100, 2)

    @Test
    fun `a decoder of the list gives its floats as they are`() {
        assertEquals(floats.toList(), read(floatBytes))
        assertEquals(emptyList<String>(), lies)
    }

    @Test
    fun `without the wish a flac is read with 16 bits, whatever the phone has`() {
        assertEquals(floats.map { (it * 32_768).toInt() / 32_768f }, read(shortBytes, floatDecoders = null))
    }

    @Test
    fun `16-bit samples that are called float never come out, and the decoder is remembered`() {
        assertThrows(OnlySixteenBitsException::class.java) { read(shortBytes.copyOf().also { it.fill(-1, 100, 200) }) }
        assertEquals(listOf("a.true.decoder"), lies)
    }

    @Test
    fun `a decoder that says 16 bits, does not start or is not there leaves 16 bits`() {
        SayingMediaCodec.encodingOf = { null }
        assertThrows(OnlySixteenBitsException::class.java) { read(shortBytes) }
        SayingMediaCodec.encodingOf = { it }
        SayingMediaCodec.failsToStart = true
        assertThrows(OnlySixteenBitsException::class.java) { read(floatBytes) }
        SayingMediaCodec.failsToStart = false
        decoder = null
        assertThrows(OnlySixteenBitsException::class.java) { read(floatBytes) }
        assertEquals(emptyList<String>(), lies)
    }

    @Test
    fun `a reader that decodes the flac itself is taken at its word`() {
        decoder = null
        SayingMediaCodec.encodingOf = { AudioFormat.ENCODING_PCM_FLOAT }
        assertEquals(floats.toList(), read(floatBytes, format = formatOf("audio/raw")))
        SayingMediaCodec.encodingOf = { null }
        assertThrows(OnlySixteenBitsException::class.java) { read(shortBytes, format = formatOf("audio/raw")) }
    }

    /** The song's undecoded packets, given in two parts; [failsAt]: the packet that can't be read. */
    private inner class MadeUpPackets(private val sound: ByteArray, private val failsAt: Int = -1) : SoundPackets {
        private var count = 0
        override val format = formatOf("audio/flac")
        override val timeUs get() = count * 1_000L

        override fun next(buffer: ByteBuffer): Int {
            if (count == failsAt) throw IOException("made up")
            val from = count * PACKET_BYTES
            if (from >= sound.size) return -1
            count++
            val size = minOf(PACKET_BYTES, sound.size - from)
            buffer.put(sound, from, size)
            return size
        }

        override fun close() {
            closed++
        }
    }

    private var opened = 0
    private var closed = 0

    private fun withPackets(open: () -> SoundPackets) = FloatDecoders({ decoder }, FloatDecoderRule::isFalseFloat, { lies.add(it) }) {
        opened++
        open()
    }

    /** As a phone does whose reader decodes a FLAC itself. */
    private val readerWith16Bits = formatOf("audio/raw")

    @Test
    fun `a flac that the reader gives with 16 bits is decoded from its own packets`() {
        for (says in listOf(null, AudioFormat.ENCODING_PCM_16BIT)) {
            val format = formatOf("audio/raw").apply { says?.let { setInteger(MediaFormat.KEY_PCM_ENCODING, it) } }
            assertEquals(floats.toList(), read(shortBytes, withPackets { MadeUpPackets(floatBytes) }, format))
        }
        assertEquals(2, opened)
        assertEquals(2, closed)
    }

    @Test
    fun `the own packets are left alone when the reader gives the flac undecoded, or more than 16 bits, or 16 are enough`() {
        val packets = withPackets { MadeUpPackets(floatBytes) }
        assertEquals(floats.toList(), read(floatBytes, packets))
        SayingMediaCodec.encodingOf = { AudioFormat.ENCODING_PCM_FLOAT }
        val float = formatOf("audio/raw").apply { setInteger(MediaFormat.KEY_PCM_ENCODING, AudioFormat.ENCODING_PCM_FLOAT) }
        assertEquals(floats.toList(), read(floatBytes, packets, float))
        SayingMediaCodec.encodingOf = { it }
        assertEquals(floats.size, read(shortBytes, floatDecoders = null, readerWith16Bits).size)
        assertEquals(0, opened)
    }

    @Test
    fun `whatever fails with the own packets leaves 16 bits`() {
        val ways = listOf<() -> SoundPackets>(
            { throw IOException("made up") },
            { MadeUpPackets(floatBytes, failsAt = 0) },
            { MadeUpPackets(floatBytes, failsAt = 3) },
            { MadeUpPackets(shortBytes.copyOf().also { it.fill(-1, 100, 200) }) },
        )
        for (open in ways) assertThrows(OnlySixteenBitsException::class.java) { read(shortBytes, withPackets(open), readerWith16Bits) }
        assertEquals(listOf("a.true.decoder"), lies)
        decoder = null
        assertThrows(OnlySixteenBitsException::class.java) { read(shortBytes, withPackets { MadeUpPackets(floatBytes) }, readerWith16Bits) }
        assertEquals("all that were opened", 4, closed)
    }

    @Test
    fun `an error of the caller and a stop are not taken for a failure of the own packets`() {
        fun errorOf(isStopped: () -> Boolean, onChunk: (DecodedChunk) -> Boolean): Throwable {
            ShadowMediaExtractor.reset()
            ShadowMediaExtractor.addTrack(DataSource.toDataSource(SONG), readerWith16Bits, shortBytes)
            return assertThrows(AudioDecodeException::class.java) {
                MediaCodecReader(RuntimeEnvironment.getApplication()) { extractor, _ -> extractor.setDataSource(SONG) }
                    .read(Uri.EMPTY, isStopped = isStopped, floatDecoders = withPackets { MadeUpPackets(floatBytes) }, onChunk = onChunk)
            }
        }
        val callers = errorOf({ false }) { throw IllegalStateException("no room") }
        assertEquals("no room", callers.cause?.message)
        assertEquals("Stopped", errorOf({ true }) { true }.message)
    }

    private companion object {
        const val SONG = "made-up-song"
        const val PACKET_BYTES = 400
    }
}

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [HungMediaCodec::class])
class MediaCodecReaderTest {
    private var questions = 0
    private val reader = MediaCodecReader(RuntimeEnvironment.getApplication()) { extractor, _ -> extractor.setDataSource(SONG) }

    @Before
    fun setUp() {
        ShadowMediaExtractor.addTrack(DataSource.toDataSource(SONG), MediaFormat.createAudioFormat("audio/flac", 44_100, 2), ByteArray(100))
    }

    @After
    fun tearDown() = ShadowMediaExtractor.reset()

    private fun errorOf(givesUpWhenHung: Boolean, stopsAt: Int) = assertThrows(AudioDecodeException::class.java) {
        reader.read(Uri.EMPTY, isStopped = { ++questions >= stopsAt }, givesUpWhenHung = givesUpWhenHung) { true }
    }.message

    @Test
    fun `a decoder that hangs is given up after 1000 waits of 10 ms, if asked for`() {
        assertEquals("The decoder hangs", errorOf(givesUpWhenHung = true, stopsAt = 5_000))
        assertEquals(1_000, questions)
    }

    @Test
    fun `the song analysis waits on, until it is stopped`() {
        assertEquals("Stopped", errorOf(givesUpWhenHung = false, stopsAt = 5_000))
        assertEquals(5_000, questions)
    }

    @Test
    fun `a decoder that hangs can be stopped`() {
        assertEquals("Stopped", errorOf(givesUpWhenHung = true, stopsAt = 3))
    }

    private companion object {
        const val SONG = "made-up-song"
    }
}
