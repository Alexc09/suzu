package dev.musicplayer.music_player.songfile

import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.muxer.BufferInfo
import androidx.media3.muxer.Mp4Muxer
import androidx.media3.muxer.MuxerException
import androidx.media3.muxer.SeekableMuxerOutput
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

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
