package dev.musicplayer.music_player.trim

import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Cuts a FLAC file on frame edges without decoding it, so every kept sample stays the same. Each
 * end lands on the nearest edge: usually within 46 ms (frames of 4096 samples at 44.1 kHz).
 * - The frames get new numbers, counted from the new start, and new CRCs.
 * - STREAMINFO gets the new length and frame sizes. Its MD5 of the sound is set to "unknown", as
 *   only decoding the whole song could tell it.
 * - The seek table is left out: its places are wrong after a cut, and players find them without it.
 * - Every other block (tags, pictures, padding…) and ID3 or APE tags around the stream stay as
 *   they are.
 * The written file is read again and compared before it is handed back.
 */
class FlacCutter : CheckingSongCutter {

    override fun canCut(channel: FileChannel): Boolean = isReadable {
        val bytes = channel.mapWhole()
        val metadata = FlacMetadata.read(bytes)
        FlacFrameHeader.parse(bytes, metadata.audioStart, bytes.limit())
            ?: throw TrimCutException("No FLAC frames")
    }

    override fun cut(source: File, target: File, range: TrimRange): CutLength {
        val bytes = source.mapWhole()
        val layout = FlacLayout.read(bytes)
        val frames = keptFrames(layout, range)
        val keptSamples = layout.sampleEdges[frames.last + 1] - layout.sampleEdges[frames.first]
        FileOutputStream(target).use { file ->
            val out = BufferedOutputStream(file)
            write(bytes, layout, frames, keptSamples, out)
            out.flush()
            file.fd.sync()
        }
        check(bytes, layout, target.mapWhole(), keptSamples)
        val sampleRate = layout.metadata.sampleRate
        // At most half a frame at each end, or one frame more than asked (see keptFrames).
        val precisionMs = layout.metadata.largestBlockSize * MS_PER_SECOND / sampleRate + 1
        val songMs = (layout.sampleEdges.last() - layout.sampleEdges.first()) * MS_PER_SECOND / sampleRate
        return CutLength(keptSamples * MS_PER_SECOND / sampleRate, precisionMs, songMs)
    }

    private fun keptFrames(layout: FlacLayout, range: TrimRange): IntRange {
        val sampleRate = layout.metadata.sampleRate.toLong()
        fun sampleAt(ms: Long) = (ms * sampleRate / MS_PER_SECOND).coerceIn(0, layout.sampleCount)
        val shortest = TrimRange.MIN_KEPT_MS * sampleRate / MS_PER_SECOND
        val startSample = sampleAt(range.startMs)
        val endSample = range.endMs?.let(::sampleAt) ?: layout.sampleCount
        if (endSample - startSample < shortest) throw TrimTooShortException()
        val edges = layout.sampleEdges
        var start = nearestEdge(edges, startSample)
        var end = nearestEdge(edges, endSample)
        // Both ends may have moved inwards: keep one frame more rather than refuse a 1 s part.
        while (edges[end] - edges[start] < shortest) if (end < layout.frameCount) end++ else start--
        return start until end
    }

    private fun nearestEdge(edges: LongArray, sample: Long): Int {
        val found = edges.binarySearch(sample)
        if (found >= 0) return found
        val after = -found - 1
        return if (sample - edges[after - 1] <= edges[after] - sample) after - 1 else after
    }

    private fun write(
        bytes: ByteBuffer,
        layout: FlacLayout,
        frames: IntRange,
        keptSamples: Long,
        out: OutputStream,
    ) {
        val metadata = layout.metadata
        // Made again for each use: a file can have millions of frames, too many to keep them all.
        fun newHeader(index: Int): NewHeader {
            val old = FlacFrameHeader.parse(bytes, layout.frameEdges[index], bytes.limit())!!
            val firstNumber =
                if (old.isVariable) layout.sampleEdges[frames.first] else frames.first.toLong()
            return NewHeader(old.bytes.size, old.withNumber(old.number - firstNumber))
        }
        var smallestFrame = Int.MAX_VALUE
        var largestFrame = 0
        for (index in frames) {
            val header = newHeader(index)
            val size = layout.frameEdges[index + 1] - layout.frameEdges[index] +
                header.bytes.size - header.oldSize
            smallestFrame = minOf(smallestFrame, size)
            largestFrame = maxOf(largestFrame, size)
        }

        out.write(bytes.copyOf(0, metadata.leadingTagsEnd + FLAC_MARK_BYTES))
        val keptBlocks = metadata.blocks.filter { it.type != FlacBlock.SEEKTABLE }
        for (block in keptBlocks) {
            val lastFlag = if (block === keptBlocks.last()) LAST_BLOCK_FLAG else 0
            val header = ByteBuffer.allocate(FlacBlock.HEADER_BYTES)
                .putInt(((lastFlag or block.type) shl 24) or block.size)
            out.write(header.array())
            val content = bytes.copyOf(block.offset, block.offset + block.size)
            if (block.type == FlacBlock.STREAMINFO) {
                updateStreamInfo(content, keptSamples, smallestFrame, largestFrame)
            }
            out.write(content)
        }
        for (index in frames) {
            val header = newHeader(index)
            val body = bytes.copyOf(
                layout.frameEdges[index] + header.oldSize, layout.frameEdges[index + 1] - CRC_BYTES,
            )
            val crc16 = HighBitFirstCrc.FLAC_FRAME
            var crc = crc16.of(header.bytes)
            for (byte in body) crc = crc16.add(crc, byte)
            out.write(header.bytes)
            out.write(body)
            out.write(crc ushr 8)
            out.write(crc)
        }
        out.write(bytes.copyOf(layout.frameEdges.last(), bytes.limit()))
    }

    private class NewHeader(val oldSize: Int, val bytes: ByteArray)

    private fun updateStreamInfo(
        content: ByteArray,
        samples: Long,
        smallestFrame: Int,
        largestFrame: Int,
    ) {
        val info = ByteBuffer.wrap(content)
        val sizesAt = FlacStreamInfo.FRAME_BYTES_OFFSET
        listOf(smallestFrame, largestFrame).forEachIndexed { i, size ->
            content[sizesAt + i * 3] = (size shr 16).toByte()
            info.putShort(sizesAt + i * 3 + 1, size.toShort())
        }
        val rateToSamples = info.getLong(FlacStreamInfo.RATE_OFFSET)
        info.putLong(
            FlacStreamInfo.RATE_OFFSET,
            (rateToSamples and FlacStreamInfo.SAMPLES_MASK.inv()) or samples,
        )
        content.fill(
            0, FlacStreamInfo.MD5_OFFSET, FlacStreamInfo.MD5_OFFSET + FlacStreamInfo.MD5_BYTES,
        )
    }

    /** Reads the written file as a new one: every frame whole, the right length, the same tags. */
    private fun check(source: ByteBuffer, old: FlacLayout, target: ByteBuffer, keptSamples: Long) {
        val new = FlacLayout.read(target)
        if (new.sampleCount != keptSamples) {
            throw TrimCutException("The new file has the wrong length")
        }
        fun tagsOf(bytes: ByteBuffer, layout: FlacLayout) = layout.metadata.blocks
            .filter { it.type != FlacBlock.STREAMINFO && it.type != FlacBlock.SEEKTABLE }
            .map { it.type to ByteBuffer.wrap(bytes.copyOf(it.offset, it.offset + it.size)) }
        if (tagsOf(source, old) != tagsOf(target, new)) {
            throw TrimCutException("The new file lost tags")
        }
    }

    private companion object {
        const val MS_PER_SECOND = 1000L
        const val FLAC_MARK_BYTES = 4
        const val LAST_BLOCK_FLAG = 0x80
        const val CRC_BYTES = 2
    }
}
