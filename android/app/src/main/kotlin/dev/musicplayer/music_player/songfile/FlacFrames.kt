package dev.musicplayer.music_player.songfile

import android.media.MediaFormat
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.DataReader
import androidx.media3.common.Format
import androidx.media3.common.util.ParsableByteArray
import androidx.media3.common.util.UnstableApi
import androidx.media3.extractor.DefaultExtractorInput
import androidx.media3.extractor.Extractor
import androidx.media3.extractor.ExtractorOutput
import androidx.media3.extractor.PositionHolder
import androidx.media3.extractor.SeekMap
import androidx.media3.extractor.TrackOutput
import androidx.media3.extractor.flac.FlacExtractor
import dev.musicplayer.music_player.analysis.SoundPackets
import dev.musicplayer.music_player.trim.FlacBlock
import dev.musicplayer.music_player.trim.FlacMetadata
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * The frames of a FLAC file as they are, found by the same Media3 reader as in the player. For phones whose own reader
 * decodes a FLAC itself, to 16 bits.
 *
 * Media3's MediaExtractorCompat would do the same, but it takes a read error for the song's end, and keeps a frame of
 * any length in memory, so a damaged file could fill it. Here an error comes out, and only one frame is held.
 * [file] is read at given places only, and is not closed here.
 */
@OptIn(UnstableApi::class)
internal class FlacFrames(file: FileChannel) : SoundPackets {
    private val frame = FlacFrame()
    private val input = DefaultExtractorInput(PlacedReader(file), 0, file.size())
    private val unusedSeek = PositionHolder()
    private val extractor = SafeExtractors {
        arrayOf(FlacExtractor(FlacExtractor.FLAG_DISABLE_ID3_METADATA or FlacExtractor.FLAG_DISABLE_ARTWORK_METADATA))
    }.createExtractors().single()
    private var isAtEnd = false

    override val format: MediaFormat

    override var timeUs = 0L
        private set

    init {
        extractor.init(OnlyTrack(frame))
        while (frame.format == null && !isAtEnd) readOn()
        format = mediaFormatOf(frame.format ?: throw IOException("The FLAC has no sound"))
    }

    override fun next(buffer: ByteBuffer): Int {
        while (!frame.isWhole) {
            if (isAtEnd) return END
            readOn()
        }
        val size = frame.size
        if (size > buffer.capacity()) throw IOException("The decoder takes ${buffer.capacity()} bytes, the frame has $size")
        buffer.clear()
        buffer.put(frame.bytes, 0, size)
        timeUs = frame.timeUs
        frame.clear()
        return size
    }

    override fun close() = extractor.release()

    private fun readOn() {
        when (extractor.read(input, unusedSeek)) {
            Extractor.RESULT_END_OF_INPUT -> isAtEnd = true
            Extractor.RESULT_SEEK -> throw IOException("The FLAC can't be read in one go")
        }
    }

    private fun mediaFormatOf(format: Format) =
        MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_FLAC, format.sampleRate, format.channelCount).apply {
            setByteBuffer(FILE_START_KEY, ByteBuffer.wrap(format.initializationData.single()))
            setInteger(MediaFormat.KEY_MAX_INPUT_SIZE, frame.bytes.size)
        }

    private companion object {
        const val END = -1

        /** Where a decoder looks for the FLAC mark and the STREAMINFO block. */
        const val FILE_START_KEY = "csd-0"
    }
}

/** Reads on from its own place, so other readers of the file are not disturbed. */
@OptIn(UnstableApi::class)
private class PlacedReader(private val file: FileChannel) : DataReader {
    private var at = 0L

    override fun read(buffer: ByteArray, offset: Int, length: Int): Int {
        // At the end it is -1, for Media3 too.
        val count = file.read(ByteBuffer.wrap(buffer, offset, length), at)
        if (count > 0) at += count
        return count
    }
}

@OptIn(UnstableApi::class)
private class OnlyTrack(private val frame: FlacFrame) : ExtractorOutput {
    override fun track(id: Int, type: Int): TrackOutput = frame

    override fun endTracks() = Unit

    override fun seekMap(seekMap: SeekMap) = Unit
}

/** Collects one frame. Media3's FLAC reader gives no byte of the next one before it has said that this one [isWhole]. */
@OptIn(UnstableApi::class)
private class FlacFrame : TrackOutput {
    var format: Format? = null
        private set

    /** As long as the longest frame of this song can be. */
    var bytes = ByteArray(0)
        private set
    var size = 0
        private set
    var timeUs = 0L
        private set
    var isWhole = false
        private set

    fun clear() {
        size = 0
        isWhole = false
    }

    override fun format(format: Format) {
        this.format = format
        val streamInfoAt = FlacMetadata.MARK.length + FlacBlock.HEADER_BYTES
        val mostSamples = ByteBuffer.wrap(format.initializationData.single()).getShort(streamInfoAt + LARGEST_BLOCK_OFFSET).toInt() and 0xFFFF
        bytes = ByteArray(mostSamples * format.channelCount * MOST_BYTES_PER_SAMPLE + MOST_OTHER_BYTES)
    }

    override fun sampleData(data: ParsableByteArray, length: Int, sampleDataPart: Int) {
        requireRoomFor(length)
        data.readBytes(bytes, size, length)
        size += length
    }

    override fun sampleData(input: DataReader, length: Int, allowEndOfInput: Boolean, sampleDataPart: Int): Int {
        requireRoomFor(length)
        val count = input.read(bytes, size, length)
        if (count > 0) size += count
        return count
    }

    /** A file with other bytes between or behind its frames gives them as part of a frame. */
    private fun requireRoomFor(count: Int) {
        if (count > bytes.size - size) throw IOException("A frame is longer than FLAC frames of this song can be")
    }

    override fun sampleMetadata(timeUs: Long, flags: Int, size: Int, offset: Int, cryptoData: TrackOutput.CryptoData?) {
        this.timeUs = timeUs
        // A file that ends before its first frame gives an empty one.
        isWhole = size > 0
    }

    private companion object {
        const val LARGEST_BLOCK_OFFSET = 2

        /** 32 bits, and one more for the difference of two channels. */
        const val MOST_BYTES_PER_SAMPLE = 5

        /** The headers in a frame, and a small tag that some programs write behind the last one. */
        const val MOST_OTHER_BYTES = 1_024
    }
}
