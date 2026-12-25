package dev.musicplayer.music_player.songfile

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.ParserException
import androidx.media3.common.util.UnstableApi
import androidx.media3.extractor.AacUtil
import androidx.media3.muxer.BufferInfo
import androidx.media3.muxer.Mp4Muxer
import androidx.media3.muxer.MuxerException
import androidx.media3.muxer.SeekableMuxerOutput
import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Writes AAC packets as an M4A into [file], a channel for reading and writing at any place that holds nothing yet. An
 * edit list tells players how much silence to leave out in front; the last packet's length ends where the song ends.
 *
 * The index stays in memory until the end and grows with the song, so there is a longest one: [fits] says it before the
 * start, and [add] throws [Reason.TOO_BIG].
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
    // In batches of a second: the index then needs a place for each second, not for each packet, and a third less memory.
    private val muxer = Mp4Muxer.Builder(ChannelOutput(file))
        .setAttemptStreamableOutputEnabled(false)
        .setSampleBatchingEnabled(true)
        .build()
    private var track = 0

    init {
        require(file.size() == 0L) { "An M4A needs a file of its own" }
    }

    override fun start(header: ByteArray): Int {
        checkHeader(header)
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

    /** An encoder may choose another profile or rate than it was asked for; players would then play it wrongly. */
    private fun checkHeader(header: ByteArray) {
        val config = try {
            AacUtil.parseAudioSpecificConfig(header)
        } catch (e: ParserException) {
            throw SongEncodeException(Reason.ENCODER_FAILED, "The AAC encoder's header is not one of AAC", e)
        }
        if (config.codecs != AAC_LC || config.sampleRateHz != sampleRateHz || config.channelCount != channels) {
            val given = "${config.codecs} with ${config.sampleRateHz} Hz and ${config.channelCount} channels"
            throw SongEncodeException(Reason.FORMAT_NOT_TAKEN, "The AAC encoder writes $given, not $AAC_LC with $sampleRateHz Hz and $channels")
        }
    }

    override fun framesOf(packet: ByteBuffer) = FRAMES_PER_PACKET

    override fun add(packet: ByteBuffer, startFrame: Long) {
        if (startFrame >= MOST_FRAMES) throw SongEncodeException(Reason.TOO_BIG, "The song is too long for an M4A")
        // The encoder uses its buffer again before the muxer writes the batch. The muxer's own copies are direct buffers,
        // which the phone frees late.
        val copy = ByteBuffer.allocate(packet.remaining()).put(packet)
        copy.flip()
        asIoFailure {
            muxer.writeSampleData(track, copy, BufferInfo(timeUs(startFrame), copy.remaining(), C.BUFFER_FLAG_KEY_FRAME))
        }
    }

    override fun finish(songFrames: Long) {
        asIoFailure {
            muxer.writeSampleData(track, ByteBuffer.allocate(0), BufferInfo(timeUs(songFrames), 0, C.BUFFER_FLAG_END_OF_STREAM))
            muxer.close()
        }
        Mp4MovieTime.countInFrames(file, songFrames, sampleRateHz)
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

        /**
         * 3 hours at 48 kHz. Writing the index then takes up to 39 MB more than the app has in use (measured on a Mac:
         * 11 MB for an hour, 25 for two, 80 for six).
         */
        private const val MOST_FRAMES = 3L * 60 * 60 * 48_000

        /** Whether an M4A of [frames] frames can be written without taking too much memory. */
        fun fits(frames: Long): Boolean = frames <= MOST_FRAMES

        /** The profile that every player knows, as the MP4 standard names it. */
        private const val AAC_LC = "mp4a.40.2"
    }
}
