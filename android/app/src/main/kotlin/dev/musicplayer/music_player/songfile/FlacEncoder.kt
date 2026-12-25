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
    openCodec: (sampleRateHz: Int, channels: Int, bits: SampleBits) -> SoundCodec,
    nanoTime: () -> Long,
) : SongEncoder {
    constructor(file: FileChannel, sampleRateHz: Int, channels: Int, bits: SampleBits) :
        this(file, sampleRateHz, channels, bits, AndroidSoundCodec::openFlac, System::nanoTime)

    private val start = file.position()
    private var streamInfo: ByteArray? = null
    private var framesOut = 0L
    private var flacFrames = 0L
    private val loop: EncoderLoop

    init {
        require(sampleRateHz > 0 && channels in 1..MOST_CHANNELS) { "$sampleRateHz Hz and $channels channels" }
        // Zeros until the end, so that no program takes a half file for a song.
        file.append(ByteBuffer.allocate(HEADER_BYTES))
        val codec = openCodec(sampleRateHz, channels, bits)
        loop = EncoderLoop("FLAC", codec, sampleRateHz, channels, bits, MOST_FRAMES_PER_INPUT, nanoTime, ::readHeader, ::writeFrame)
    }

    override fun write(samples: FloatArray, frames: Int) = loop.write(samples, frames)

    /** The file's position is then behind the FLAC. */
    override fun finish() {
        loop.closeOnFailure {
            val framesIn = loop.framesIn
            if (framesIn == 0L) throw SongEncodeException(Reason.ENCODER_FAILED, "There is no sound to finish")
            loop.end()
            if (framesOut != framesIn) {
                throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder gave $framesOut of $framesIn frames")
            }
            file.overwrite(header(), start)
        }
        close()
    }

    override fun close() = loop.close()

    private fun writeFrame(bytes: ByteBuffer) {
        val header = FlacFrameHeader.parse(bytes, bytes.position(), bytes.limit())
        val expected = if (header?.isVariable == true) framesOut else flacFrames
        if (header == null || header.number != expected) {
            throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder gave something else than frame $flacFrames")
        }
        file.append(bytes)
        flacFrames++
        framesOut += header.blockSize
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
    }
}
