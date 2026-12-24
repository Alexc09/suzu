package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import dev.musicplayer.music_player.trim.FlacBlock
import dev.musicplayer.music_player.trim.FlacFrameHeader
import dev.musicplayer.music_player.trim.FlacMetadata
import dev.musicplayer.music_player.trim.FlacStreamInfo
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Writes sound as a FLAC into [file], from the file's position on, with the phone's encoder. The encoder gives the
 * frames; the file's start is written here, because it holds the length, which is known only at the end. So [file]
 * must be one that can be written at any place (not opened for appending), and nobody else may move its position
 * before [finish].
 *
 * Every frame that comes back is counted. An encoder that loses sound gives a [SongEncodeException], not a file with a
 * wrong length: Android 7 to 8.1's own encoder never gives the last frame back. Use it on one thread.
 */
class FlacEncoder internal constructor(
    private val file: FileChannel,
    private val sampleRateHz: Int,
    private val channels: Int,
    private val bits: SampleBits,
    openCodec: (sampleRateHz: Int, channels: Int, bits: SampleBits) -> FlacCodec,
    private val nanoTime: () -> Long,
) : SongEncoder {
    constructor(file: FileChannel, sampleRateHz: Int, channels: Int, bits: SampleBits) :
        this(file, sampleRateHz, channels, bits, AndroidFlacCodec::open, System::nanoTime)

    private val start = file.position()
    private val dither = Dither(bits)
    private val rounded = IntArray(MOST_FRAMES_PER_INPUT * channels)
    private var codec: FlacCodec? = null
    private var streamInfo: ByteArray? = null
    private var framesIn = 0L
    private var framesOut = 0L
    private var flacFrames = 0L
    private var hasEnded = false

    /** When the encoder last took or gave something. */
    private var lastMoveNs = 0L

    init {
        require(sampleRateHz > 0 && channels in 1..MOST_CHANNELS) { "$sampleRateHz Hz and $channels channels" }
        // Zeros until the end, so that no program takes a half file for a song.
        file.append(ByteBuffer.allocate(HEADER_BYTES))
        codec = openCodec(sampleRateHz, channels, bits)
    }

    override fun write(samples: FloatArray, frames: Int) {
        requireWholePiece(samples, frames, channels)
        closeOnFailure { codec ->
            var done = 0
            while (done < frames) {
                val input = waitForInput(codec)
                val bytesPerFrame = channels * bytesPerInputSample
                val count = minOf(frames - done, MOST_FRAMES_PER_INPUT, input.remaining() / bytesPerFrame)
                if (count == 0) throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder's buffer is too small")
                dither.round(samples, done * channels, count * channels, rounded)
                for (i in 0 until count * channels) put(input, rounded[i])
                codec.queue(count * bytesPerFrame, timeUs(), isEnd = false)
                framesIn += count
                done += count
            }
        }
    }

    /** The file's position is then behind the FLAC. */
    override fun finish() {
        closeOnFailure { codec ->
            if (framesIn == 0L) throw SongEncodeException(Reason.ENCODER_FAILED, "There is no sound to finish")
            waitForInput(codec)
            codec.queue(0, timeUs(), isEnd = true)
            lastMoveNs = nanoTime()
            while (!hasEnded) {
                take(codec, OUTPUT_WAIT_US)
                failWhenHung()
            }
            if (framesOut != framesIn) {
                throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder gave $framesOut of $framesIn frames")
            }
            file.overwrite(header(), start)
        }
        close()
    }

    override fun close() {
        codec?.close()
        codec = null
    }

    private val bytesPerInputSample get() = if (bits == SampleBits.SIXTEEN) Short.SIZE_BYTES else Float.SIZE_BYTES

    /** A float holds every 24-bit number exactly, so the encoder gets back just what was rounded here. */
    private fun put(input: ByteBuffer, sample: Int) {
        if (bits == SampleBits.SIXTEEN) input.putShort(sample.toShort()) else input.putFloat(sample.toFloat() / bits.fullScale)
    }

    private fun timeUs() = framesIn * MICROS_PER_SECOND / sampleRateHz

    /**
     * Empties the encoder before each piece: with no room for its output it takes no input (and the one of Android 8
     * to 10 stops the phone's media service when it has only one free place at the start).
     */
    private fun waitForInput(codec: FlacCodec): ByteBuffer {
        lastMoveNs = nanoTime()
        while (true) {
            while (take(codec, waitUs = 0) != FlacCodec.Output.NOTHING_YET) {
                if (hasEnded) throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder ended before the song")
                failWhenHung()
            }
            codec.freeInput(INPUT_WAIT_US)?.let { return it }
            failWhenHung()
        }
    }

    private fun failWhenHung() {
        if (nanoTime() - lastMoveNs > MOST_WAIT_NS) {
            throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder did nothing for ${MOST_WAIT_NS / 1_000_000_000} s")
        }
    }

    private fun take(codec: FlacCodec, waitUs: Long): FlacCodec.Output {
        val output = codec.takeOutput(waitUs) { bytes, isHeader ->
            if (isHeader) readHeader(bytes) else writeFrame(bytes)
        }
        if (output == FlacCodec.Output.END) hasEnded = true
        return output
    }

    private fun writeFrame(bytes: ByteBuffer) {
        val header = FlacFrameHeader.parse(bytes, bytes.position(), bytes.limit())
        val expected = if (header?.isVariable == true) framesOut else flacFrames
        if (header == null || header.number != expected) {
            throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder gave something else than frame $flacFrames")
        }
        file.append(bytes)
        flacFrames++
        framesOut += header.blockSize
        lastMoveNs = nanoTime()
    }

    /** Keeps the encoder's STREAMINFO: only it knows its block sizes. */
    private fun readHeader(bytes: ByteBuffer) {
        if (streamInfo != null) return
        val at = bytes.position()
        val infoAt = FlacMetadata.MARK.length + FlacBlock.HEADER_BYTES
        val isFlac = bytes.remaining() >= HEADER_BYTES &&
            FlacMetadata.MARK.indices.all { bytes.get(at + it).toInt() == FlacMetadata.MARK[it].code } &&
            bytes.get(at + FlacMetadata.MARK.length).toInt() and TYPE_MASK == FlacBlock.STREAMINFO
        if (!isFlac) throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder's header is not one of a FLAC")
        val info = ByteArray(FlacStreamInfo.BYTES) { bytes.get(at + infoAt + it) }
        val format = ByteBuffer.wrap(info).getLong(FlacStreamInfo.RATE_OFFSET) and FlacStreamInfo.SAMPLES_MASK.inv()
        val wanted = (sampleRateHz.toLong() shl 44) or ((channels - 1L) shl 41) or ((bits.count - 1L) shl 36)
        if (format != wanted) {
            throw SongEncodeException(Reason.FORMAT_NOT_TAKEN, "The FLAC encoder writes another rate, channels or bits than asked")
        }
        streamInfo = info
    }

    /** The mark and STREAMINFO as the only block; tags come later. */
    private fun header(): ByteBuffer {
        val info = streamInfo ?: throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder gave no header")
        FlacStreamInfo.setSound(info, framesOut, smallestFrame = 0, largestFrame = 0)
        val header = ByteBuffer.allocate(HEADER_BYTES)
        header.put(FlacMetadata.MARK.toByteArray(Charsets.US_ASCII))
        header.putInt(((LAST_BLOCK_FLAG or FlacBlock.STREAMINFO) shl 24) or info.size).put(info)
        header.flip()
        return header
    }

    private inline fun closeOnFailure(work: (FlacCodec) -> Unit) {
        val codec = checkNotNull(codec) { "The FLAC is closed" }
        try {
            work(codec)
        } catch (e: Throwable) {
            close()
            throw e
        }
    }

    companion object {
        /**
         * The encoder of Android 7 to 10 takes no more at once, and puts all FLAC frames of one input over each other
         * at the same place. No block of the encoder is shorter than this, so one input never gives two frames.
         */
        internal const val MOST_FRAMES_PER_INPUT = 1152

        private const val MOST_CHANNELS = 2
        private const val HEADER_BYTES = 4 + FlacBlock.HEADER_BYTES + FlacStreamInfo.BYTES
        private const val LAST_BLOCK_FLAG = 0x80
        private const val TYPE_MASK = 0x7F
        private const val MICROS_PER_SECOND = 1_000_000L

        /** Short: while it waits for input, finished output is not fetched. */
        private const val INPUT_WAIT_US = 2_000L
        private const val OUTPUT_WAIT_US = 10_000L

        /** An encoder that does nothing for so long hangs; a busy phone needs milliseconds. */
        private const val MOST_WAIT_NS = 10_000_000_000L
    }
}
