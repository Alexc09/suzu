package dev.musicplayer.music_player.songfile

import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel

/**
 * Writes sound as a PCM WAV into [file], from the file's position on. The header holds the sizes, which are known only
 * at the end, so [finish] goes back to write it: [file] must be one that can be written at any place (not opened for
 * appending), and nobody else may move its position before that.
 *
 * A WAV can't be bigger than 4 GB: [fits] says it before the start, and [write] throws
 * [SongEncodeException.Reason.TOO_BIG] before it writes a sample too many. Use it on one thread.
 */
class WavEncoder(
    private val file: FileChannel,
    private val sampleRateHz: Int,
    private val channels: Int,
    private val bits: SampleBits,
) : SongEncoder {
    private val start = file.position()
    private val dither = Dither(bits)
    private val bytesPerFrame = channels * bits.bytes
    private val rounded = IntArray(FRAMES_PER_BLOCK * channels)
    private val block = ByteBuffer.allocate(FRAMES_PER_BLOCK * bytesPerFrame).order(ByteOrder.LITTLE_ENDIAN)
    private var frames = 0L
    private var isOpen = true

    init {
        require(sampleRateHz > 0 && channels in 1..MOST_CHANNELS) { "$sampleRateHz Hz and $channels channels" }
        // Zeros until the end, so that no program takes a half file for a song.
        file.append(ByteBuffer.allocate(HEADER_BYTES))
    }

    override fun write(samples: FloatArray, frames: Int) {
        check(isOpen) { "The WAV is closed" }
        requireWholePiece(samples, frames, channels)
        if (!fits(this.frames + frames, channels, bits)) {
            throw SongEncodeException(SongEncodeException.Reason.TOO_BIG, "A WAV can't be bigger than 4 GB")
        }
        var done = 0
        while (done < frames) {
            val count = minOf(FRAMES_PER_BLOCK, frames - done)
            dither.round(samples, done * channels, count * channels, rounded)
            block.clear()
            for (i in 0 until count * channels) put(rounded[i])
            block.flip()
            file.append(block)
            done += count
        }
        this.frames += frames
    }

    private fun put(sample: Int) {
        if (bits == SampleBits.SIXTEEN) {
            block.putShort(sample.toShort())
        } else {
            block.putShort(sample.toShort()).put((sample shr Short.SIZE_BITS).toByte())
        }
    }

    /** The file's position is then behind the WAV. */
    override fun finish() {
        check(isOpen) { "The WAV is closed" }
        val soundBytes = frames * bytesPerFrame
        if (soundBytes % 2 != 0L) file.append(ByteBuffer.allocate(1))
        file.overwrite(header(soundBytes), start)
        close()
    }

    override fun close() {
        isOpen = false
    }

    private fun header(soundBytes: Long): ByteBuffer {
        val header = ByteBuffer.allocate(HEADER_BYTES).order(ByteOrder.LITTLE_ENDIAN)
        header.put(ascii("RIFF")).putInt(riffBytes(soundBytes).toInt()).put(ascii("WAVE"))
        header.put(ascii("fmt ")).putInt(FMT_BYTES)
            .putShort(FORMAT_PCM).putShort(channels.toShort())
            .putInt(sampleRateHz).putInt(sampleRateHz * bytesPerFrame)
            .putShort(bytesPerFrame.toShort()).putShort(bits.count.toShort())
        header.put(ascii("data")).putInt(soundBytes.toInt())
        header.flip()
        return header
    }

    private fun ascii(name: String) = name.toByteArray(Charsets.US_ASCII)

    companion object {
        /** Whether a WAV can hold [frames] frames. */
        fun fits(frames: Long, channels: Int, bits: SampleBits): Boolean =
            riffBytes(frames * channels * bits.bytes) <= MOST_RIFF_BYTES

        /** The size of a WAV of [frames] frames. */
        fun bytesFor(frames: Long, channels: Int, bits: SampleBits): Long =
            RIFF_SIZE_END + riffBytes(frames * channels * bits.bytes)

        /** What the header gives as the file's size: all after that number, with the byte that makes the sound's bytes even. */
        private fun riffBytes(soundBytes: Long): Long = HEADER_BYTES - RIFF_SIZE_END + soundBytes + soundBytes % 2

        private const val HEADER_BYTES = 44
        private const val RIFF_SIZE_END = 8
        private const val FMT_BYTES = 16
        private const val FORMAT_PCM: Short = 1
        private const val MOST_RIFF_BYTES = 0xFFFFFFFFL
        private const val MOST_CHANNELS = 2
        private const val FRAMES_PER_BLOCK = 4096
    }
}
