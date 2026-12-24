package dev.musicplayer.music_player.songfile

import android.media.MediaCodec
import android.media.MediaCodecInfo.CodecProfileLevel
import android.media.MediaFormat
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.muxer.BufferInfo
import androidx.media3.muxer.Mp4Muxer
import androidx.media3.muxer.MuxerException
import androidx.media3.muxer.SeekableMuxerOutput
import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel
import kotlin.math.abs
import kotlin.math.sqrt
import kotlin.random.Random

/** Where a [PacketEncoder] puts its packets. */
internal interface PacketFile {
    /** Begins the file with the encoder's [header], and returns how many frames of silence the encoder puts in front. */
    fun start(header: ByteArray): Int

    fun framesOf(packet: ByteBuffer): Int

    /** Adds the packet whose sound begins at [startFrame] of the song: negative for the silence in front. */
    fun add(packet: ByteBuffer, startFrame: Long)

    /** Makes the file whole, with a length of [songFrames]: what the packets hold after that is not to be heard. */
    fun finish(songFrames: Long)
}

/**
 * Writes sound with an encoder that packs a fixed time of it into each packet (AAC, Opus). Players hear as many frames
 * as went in: the [PacketFile] tells them what to leave out at both ends. An encoder that gives back less sound than
 * it got gives a [SongEncodeException]. Use it on one thread.
 */
internal class PacketEncoder(
    private val sampleRateHz: Int,
    private val channels: Int,
    private val file: PacketFile,
    private val nanoTime: () -> Long = System::nanoTime,
    openCodec: () -> FlacCodec,
) : SongEncoder {
    private val dither = Dither(SampleBits.SIXTEEN)
    private val rounded = IntArray(MOST_FRAMES_PER_INPUT * channels)
    private var codec: FlacCodec? = openCodec()
    private var silenceInFront: Int? = null
    private var framesIn = 0L
    private var framesOut = 0L

    /** Known once the whole song went in. */
    private var songFrames: Long? = null
    private var hasEnded = false

    /** When the encoder last took or gave something. */
    private var lastMoveNs = 0L

    override fun write(samples: FloatArray, frames: Int) {
        requireWholePiece(samples, frames, channels)
        closeOnFailure { codec -> feed(codec, samples, frames) }
    }

    override fun finish() {
        closeOnFailure { codec ->
            if (framesIn == 0L) throw failed("There is no sound to finish")
            val song = framesIn
            songFrames = song
            // Pushes the song's last sound out, also of an encoder that keeps back as much as it put in front.
            feed(codec, FloatArray(END_SILENCE_FRAMES * channels), END_SILENCE_FRAMES)
            waitForInput(codec)
            codec.queue(0, timeUs(), isEnd = true)
            lastMoveNs = nanoTime()
            while (!hasEnded) {
                take(codec, OUTPUT_WAIT_US)
                failWhenHung()
            }
            val heard = framesOut - (silenceInFront ?: throw failed("The encoder gave no header"))
            if (heard < song) throw failed("The encoder gave $heard of $song frames")
            file.finish(song)
        }
        close()
    }

    override fun close() {
        codec?.close()
        codec = null
    }

    private fun feed(codec: FlacCodec, samples: FloatArray, frames: Int) {
        val bytesPerFrame = channels * Short.SIZE_BYTES
        var done = 0
        while (done < frames) {
            val input = waitForInput(codec)
            val count = minOf(frames - done, MOST_FRAMES_PER_INPUT, input.remaining() / bytesPerFrame)
            if (count == 0) throw failed("The encoder's buffer is too small")
            dither.round(samples, done * channels, count * channels, rounded)
            for (i in 0 until count * channels) input.putShort(rounded[i].toShort())
            codec.queue(count * bytesPerFrame, timeUs(), isEnd = false)
            framesIn += count
            done += count
        }
    }

    private fun timeUs() = framesIn * C.MICROS_PER_SECOND / sampleRateHz

    /** Empties the encoder first: with no room for its output it takes no input. */
    private fun waitForInput(codec: FlacCodec): ByteBuffer {
        lastMoveNs = nanoTime()
        while (true) {
            while (take(codec, waitUs = 0) != FlacCodec.Output.NOTHING_YET) {
                if (hasEnded) throw failed("The encoder ended before the song")
                failWhenHung()
            }
            codec.freeInput(INPUT_WAIT_US)?.let { return it }
            failWhenHung()
        }
    }

    private fun take(codec: FlacCodec, waitUs: Long): FlacCodec.Output {
        val output = codec.takeOutput(waitUs) { bytes, isHeader -> if (isHeader) start(bytes) else add(bytes) }
        if (output == FlacCodec.Output.END) hasEnded = true
        return output
    }

    private fun start(header: ByteBuffer) {
        if (silenceInFront != null) return
        silenceInFront = file.start(ByteArray(header.remaining()).also { header.duplicate().get(it) })
    }

    private fun add(packet: ByteBuffer) {
        lastMoveNs = nanoTime()
        val startFrame = framesOut - (silenceInFront ?: throw failed("The encoder gave no header"))
        framesOut += file.framesOf(packet)
        val end = songFrames
        // A packet that starts after the song holds only the silence that was put behind it.
        if (end == null || startFrame < end) file.add(packet, startFrame)
    }

    private fun failWhenHung() {
        if (nanoTime() - lastMoveNs > MOST_WAIT_NS) throw failed("The encoder did nothing for too long")
    }

    private fun failed(message: String) = SongEncodeException(Reason.ENCODER_FAILED, message)

    private inline fun closeOnFailure(work: (FlacCodec) -> Unit) {
        val codec = checkNotNull(codec) { "The file is closed" }
        try {
            work(codec)
        } catch (e: Throwable) {
            close()
            throw e
        }
    }

    private companion object {
        /** More than any encoder puts in front, and a packet. */
        const val END_SILENCE_FRAMES = 8_192
        const val MOST_FRAMES_PER_INPUT = 1_024
        const val INPUT_WAIT_US = 2_000L
        const val OUTPUT_WAIT_US = 10_000L
        const val MOST_WAIT_NS = 10_000_000_000L
    }
}

/**
 * Writes AAC packets as an M4A into [file], a channel for reading and writing at any place that holds nothing yet. An
 * edit list tells players how much silence to leave out in front; the last packet's length ends where the song ends.
 */
@OptIn(UnstableApi::class)
internal class M4aFile(
    private val file: FileChannel,
    private val sampleRateHz: Int,
    private val channels: Int,
    private val bitsPerSecond: Int,
    private val silenceInFront: Int,
) : PacketFile {
    // Not streamable: that would keep 400 KB free at the start and rewrite the index every second.
    private val muxer = Mp4Muxer.Builder(ChannelOutput(file)).setAttemptStreamableOutputEnabled(false).build()
    private var track = 0

    init {
        require(file.size() == 0L) { "An M4A needs a file of its own" }
    }

    override fun start(header: ByteArray): Int {
        val format = Format.Builder()
            .setSampleMimeType(MimeTypes.AUDIO_AAC)
            .setSampleRate(sampleRateHz)
            .setChannelCount(channels)
            .setAverageBitrate(bitsPerSecond)
            .setInitializationData(listOf(header))
            .build()
        track = asIoFailure { muxer.addTrack(format) }
        return silenceInFront
    }

    override fun framesOf(packet: ByteBuffer) = FRAMES_PER_PACKET

    override fun add(packet: ByteBuffer, startFrame: Long) = asIoFailure {
        muxer.writeSampleData(track, packet, BufferInfo(timeUs(startFrame), packet.remaining(), C.BUFFER_FLAG_KEY_FRAME))
    }

    override fun finish(songFrames: Long) {
        asIoFailure {
            muxer.writeSampleData(track, ByteBuffer.allocate(0), BufferInfo(timeUs(songFrames), 0, C.BUFFER_FLAG_END_OF_STREAM))
            muxer.close()
        }
        file.position(file.size())
    }

    /** Rounded to the nearest, so that the muxer gets the exact frame back from it. */
    private fun timeUs(frame: Long): Long = Math.floorDiv(frame * C.MICROS_PER_SECOND + sampleRateHz / 2, sampleRateHz.toLong())

    /** The disk's own errors must come out: the save tells a full disk from the rest. */
    private inline fun <T> asIoFailure(write: () -> T): T = try {
        write()
    } catch (e: MuxerException) {
        throw e.cause as? IOException ?: IOException("The M4A could not be written", e)
    }

    private class ChannelOutput(private val file: FileChannel) : SeekableMuxerOutput {
        override fun getPosition() = file.position()

        override fun setPosition(position: Long) {
            file.position(position)
        }

        override fun getSize() = file.size()

        override fun truncate(size: Long) {
            file.truncate(size)
        }

        /** The muxer counts on all bytes being written at once. */
        override fun write(bytes: ByteBuffer): Int = bytes.remaining().also { file.append(bytes) }

        override fun isOpen() = file.isOpen

        /** The one who opened the file closes it. */
        override fun close() = Unit
    }

    companion object {
        const val FRAMES_PER_PACKET = 1_024
    }
}

/**
 * Finds how many frames of silence an encoder puts in front: [testSound] goes through the encoder and a decoder, and
 * [framesInFront] looks where its noise is then. Noise is like itself at one place only, so the answer is exact.
 */
internal object EncoderSilence {
    const val TEST_FRAMES = 12_288
    private const val NOISE_START = 4_096
    private const val NOISE_FRAMES = 4_096
    private const val MOST_SILENCE_FRAMES = 4_096
    private const val NOISE_PEAK = 0.25f

    /** Two encoders gave over 0.9 at the right place and under 0.2 at all others. */
    private const val LEAST_LIKENESS = 0.6

    private val noise = Random(1).let { random -> FloatArray(NOISE_FRAMES) { (random.nextFloat() * 2 - 1) * NOISE_PEAK } }

    /** Silence, noise that is the same in all channels, silence. Interleaved. */
    fun testSound(channels: Int) = FloatArray(TEST_FRAMES * channels).also { sound ->
        for (i in noise.indices) for (channel in 0 until channels) sound[(NOISE_START + i) * channels + channel] = noise[i]
    }

    /** Null when the noise is not found in [decoded] (interleaved). */
    fun framesInFront(decoded: ShortArray, channels: Int): Int? {
        val first = FloatArray(decoded.size / channels) { decoded[it * channels].toFloat() }
        val latest = minOf(MOST_SILENCE_FRAMES, first.size - NOISE_START - NOISE_FRAMES)
        val best = (0..latest).maxByOrNull { likeness(first, NOISE_START + it) } ?: return null
        return best.takeIf { likeness(first, NOISE_START + best) >= LEAST_LIKENESS }
    }

    private fun likeness(sound: FloatArray, at: Int): Double {
        var product = 0.0
        var soundPower = 0.0
        var noisePower = 0.0
        for (i in noise.indices) {
            val sample = sound[at + i]
            product += sample * noise[i]
            soundPower += sample * sample
            noisePower += noise[i] * noise[i]
        }
        return if (soundPower == 0.0) 0.0 else abs(product) / sqrt(soundPower * noisePower)
    }
}

/** Writes sound as an M4A with the phone's AAC encoder. */
internal object AacEncoder {
    private const val TAG = "SongFile"
    private const val HEADER_KEY = "csd-0"
    private const val WAIT_US = 10_000L

    /** Of [WAIT_US]: a decoder that gives nothing for 2 s fails. */
    private const val MOST_IDLE_WAITS = 200

    /** What Android's own encoder puts in front (1,024 + 576 frames): `DELAY_AAC` in its source, aacenc_lib.cpp. */
    private const val USUAL_SILENCE_FRAMES = 1_600

    fun open(file: FileChannel, sampleRateHz: Int, channels: Int, bitsPerSecond: Int): SongEncoder {
        val codec = { openCodec(sampleRateHz, channels, bitsPerSecond) }
        val silence = silenceInFront(sampleRateHz, channels, codec)
        return PacketEncoder(sampleRateHz, channels, M4aFile(file, sampleRateHz, channels, bitsPerSecond, silence), openCodec = codec)
    }

    /** Android does not say how much it is, and phone makers have their own encoders, so it is measured before each song. */
    private fun silenceInFront(sampleRateHz: Int, channels: Int, openCodec: () -> FlacCodec): Int {
        val aac = KeptPackets()
        PacketEncoder(sampleRateHz, channels, aac, openCodec = openCodec).use {
            it.write(EncoderSilence.testSound(channels), EncoderSilence.TEST_FRAMES)
            it.finish()
        }
        val measured = try {
            EncoderSilence.framesInFront(decoded(aac, sampleRateHz, channels), channels)
        } catch (e: IOException) {
            Log.w(TAG, "The AAC test sound could not be decoded", e)
            null
        } catch (e: IllegalStateException) {
            Log.w(TAG, "The AAC decoder failed on the test sound", e)
            null
        }
        if (measured == null) Log.w(TAG, "The silence of the AAC encoder is not known; using the usual one")
        return measured ?: USUAL_SILENCE_FRAMES
    }

    private fun decoded(aac: KeptPackets, sampleRateHz: Int, channels: Int): ShortArray {
        val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, sampleRateHz, channels)
        format.setByteBuffer(HEADER_KEY, ByteBuffer.wrap(aac.header))
        val samples = ShortArray(aac.packets.size * M4aFile.FRAMES_PER_PACKET * channels)
        var count = 0
        val info = MediaCodec.BufferInfo()
        val codec = MediaCodec.createDecoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
        try {
            codec.configure(format, null, null, 0)
            codec.start()
            var next = 0
            var idleWaits = 0
            while (true) {
                val input = if (next <= aac.packets.size) codec.dequeueInputBuffer(0) else -1
                if (input >= 0) {
                    val packet = aac.packets.getOrNull(next++)
                    if (packet != null) codec.getInputBuffer(input)!!.put(packet)
                    codec.queueInputBuffer(input, 0, packet?.size ?: 0, 0, if (packet == null) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0)
                }
                val output = codec.dequeueOutputBuffer(info, WAIT_US)
                idleWaits = if (output == MediaCodec.INFO_TRY_AGAIN_LATER && input < 0) idleWaits + 1 else 0
                if (idleWaits > MOST_IDLE_WAITS) throw IOException("The AAC decoder hangs")
                if (output < 0) continue
                val sound = codec.getOutputBuffer(output)!!.order(ByteOrder.nativeOrder())
                sound.limit(info.offset + info.size).position(info.offset)
                val taken = minOf(info.size / Short.SIZE_BYTES, samples.size - count)
                sound.asShortBuffer().get(samples, count, taken)
                count += taken
                codec.releaseOutputBuffer(output, false)
                if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return samples.copyOf(count)
            }
        } finally {
            codec.release()
        }
    }

    private fun openCodec(sampleRateHz: Int, channels: Int, bitsPerSecond: Int): FlacCodec {
        val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, sampleRateHz, channels)
        format.setInteger(MediaFormat.KEY_AAC_PROFILE, CodecProfileLevel.AACObjectLC)
        format.setInteger(MediaFormat.KEY_BIT_RATE, bitsPerSecond)
        return AndroidFlacCodec.openEncoder(format, "AAC")
    }

    /** Keeps the few packets of the test sound. */
    private class KeptPackets : PacketFile {
        var header = ByteArray(0)
            private set
        val packets = ArrayList<ByteArray>()

        override fun start(header: ByteArray): Int {
            this.header = header
            return 0
        }

        override fun framesOf(packet: ByteBuffer) = M4aFile.FRAMES_PER_PACKET

        override fun add(packet: ByteBuffer, startFrame: Long) {
            packets += ByteArray(packet.remaining()).also { packet.get(it) }
        }

        override fun finish(songFrames: Long) = Unit
    }
}
