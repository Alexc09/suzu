package dev.musicplayer.music_player.trim

import java.nio.ByteBuffer

/** One metadata block: its type, and where its content (after the 4-byte header) is. */
class FlacBlock(val type: Int, val offset: Int, val size: Int) {
    companion object {
        const val STREAMINFO = 0
        const val SEEKTABLE = 3
        const val HEADER_BYTES = 4
    }
}

/**
 * What stands before a FLAC file's sound: ID3v2 tags (some programs put them there), the `fLaC`
 * mark and the metadata blocks. Byte offsets are into the whole file.
 */
class FlacMetadata private constructor(
    val leadingTagsEnd: Int,
    val blocks: List<FlacBlock>,
    val audioStart: Int,
    val sampleRate: Int,
    val largestBlockSize: Int,
    val bitsPerSample: Int,
    /** Samples per channel the file says it has; 0 when it does not say. */
    val declaredSamples: Long,
) {
    companion object {
        /**
         * The longest frame that is cut. Each end lands on the nearest frame edge, so it is at
         * most half of this (0.1 s) from the chosen time. Usual files have 4096 samples (93 ms).
         */
        private const val LONGEST_FRAME_MS = 200
        /** The first bytes of the file itself, after any tags in front. */
        const val MARK = "fLaC"
        private const val INVALID_TYPE = 127

        /** Throws [TrimCutException] when this is not a FLAC file the app can cut. */
        fun read(bytes: ByteBuffer): FlacMetadata {
            val mark = Mp3Layout.leadingTagsEnd(bytes)
            var position = mark + MARK.length
            if (position > bytes.limit() ||
                MARK.indices.any { bytes.get(mark + it).toInt() != MARK[it].code }
            ) {
                throw TrimCutException("Not a FLAC file")
            }
            val blocks = ArrayList<FlacBlock>()
            do {
                if (position + FlacBlock.HEADER_BYTES > bytes.limit()) {
                    throw TrimCutException("The metadata is cut off")
                }
                val header = bytes.getInt(position)
                val block = FlacBlock(
                    (header ushr 24) and 0x7F,
                    position + FlacBlock.HEADER_BYTES,
                    header and 0xFFFFFF,
                )
                if (block.type == INVALID_TYPE || block.size > bytes.limit() - block.offset) {
                    throw TrimCutException("Bad metadata block")
                }
                blocks += block
                position = block.offset + block.size
                val isLast = header < 0
            } while (!isLast)
            val info = blocks.first()
            if (info.type != FlacBlock.STREAMINFO || info.size != FlacStreamInfo.BYTES ||
                blocks.count { it.type == FlacBlock.STREAMINFO } != 1
            ) {
                throw TrimCutException("Bad STREAMINFO block")
            }
            val rateToSamples = bytes.getLong(info.offset + FlacStreamInfo.RATE_OFFSET)
            val sampleRate = (rateToSamples ushr 44).toInt()
            val largestBlockSize = bytes.getShort(info.offset + 2).toInt() and 0xFFFF
            if (sampleRate == 0 || largestBlockSize == 0) {
                throw TrimCutException("Bad STREAMINFO values")
            }
            if (largestBlockSize * 1000L > LONGEST_FRAME_MS.toLong() * sampleRate) {
                throw TrimCutException(
                    "Frames of $largestBlockSize samples are too long to cut at the right place",
                )
            }
            return FlacMetadata(
                mark,
                blocks,
                position,
                sampleRate,
                largestBlockSize,
                bitsPerSample = ((rateToSamples ushr 36) and 0x1F).toInt() + 1,
                declaredSamples = rateToSamples and FlacStreamInfo.SAMPLES_MASK,
            )
        }
    }
}

/** Where the changing values stand in a STREAMINFO block. */
object FlacStreamInfo {
    const val BYTES = 34

    /** The smallest and largest frame in bytes, 3 bytes each. */
    const val FRAME_BYTES_OFFSET = 4

    /** 8 bytes: sample rate (20 bits), channels (3), bits per sample (5), total samples (36). */
    const val RATE_OFFSET = 10
    const val SAMPLES_MASK = (1L shl 36) - 1
    const val MD5_OFFSET = 18
    const val MD5_BYTES = 16

    /**
     * Gives the block [content] the length of a new sound and its smallest and largest frame in bytes (0 = not
     * known). The MD5 of the sound is set to "not known".
     */
    fun setSound(content: ByteArray, samples: Long, smallestFrame: Int, largestFrame: Int) {
        val info = ByteBuffer.wrap(content)
        listOf(smallestFrame, largestFrame).forEachIndexed { i, size ->
            content[FRAME_BYTES_OFFSET + i * 3] = (size shr 16).toByte()
            info.putShort(FRAME_BYTES_OFFSET + i * 3 + 1, size.toShort())
        }
        val rateToSamples = info.getLong(RATE_OFFSET)
        info.putLong(RATE_OFFSET, (rateToSamples and SAMPLES_MASK.inv()) or samples)
        content.fill(0, MD5_OFFSET, MD5_OFFSET + MD5_BYTES)
    }
}

/** A FLAC file's [metadata] and all its frames, every one checked with its CRC-16. */
class FlacLayout private constructor(
    val metadata: FlacMetadata,
    /** Where each frame starts, and after the last one where the sound ends. */
    val frameEdges: IntArray,
    /** Samples before each frame, and after the last one all samples. */
    val sampleEdges: LongArray,
) {
    val frameCount: Int get() = frameEdges.size - 1
    val sampleCount: Long get() = sampleEdges.last()

    companion object {
        /**
         * Reads all of [bytes]. Throws [TrimCutException] for a damaged or cut-off file, so that
         * no file is cut on a guess.
         */
        fun read(bytes: ByteBuffer): FlacLayout {
            val metadata = FlacMetadata.read(bytes)
            val end = Mp3Layout.trailingTagsStart(bytes, metadata.audioStart)
            val frameEdges = IntList()
            val sampleEdges = LongList()
            val first = FlacFrameHeader.parse(bytes, metadata.audioStart, end)
                ?: throw TrimCutException("No FLAC frames")
            var header = first
            var samples = 0L
            var position = metadata.audioStart
            while (true) {
                val expectedNumber = if (first.isVariable) samples else frameEdges.size.toLong()
                if (header.number != expectedNumber ||
                    header.blockSize > metadata.largestBlockSize
                ) {
                    throw TrimCutException("Frame ${frameEdges.size} does not follow on")
                }
                frameEdges.add(position)
                sampleEdges.add(samples)
                samples += header.blockSize
                position = frameEnd(bytes, position, header, metadata.bitsPerSample, end)
                if (position == end) break
                val isShort = header.blockSize != first.blockSize
                if (isShort && !first.isVariable) {
                    throw TrimCutException("A short frame before the end")
                }
                header = FlacFrameHeader.parse(bytes, position, end)
                    ?.takeIf { it.isVariable == first.isVariable }
                    ?: throw TrimCutException("Something else than a frame after a frame")
            }
            if (metadata.declaredSamples != 0L && metadata.declaredSamples != samples) {
                throw TrimCutException(
                    "The file has $samples samples, not ${metadata.declaredSamples}",
                )
            }
            frameEdges.add(end)
            sampleEdges.add(samples)
            return FlacLayout(metadata, frameEdges.toArray(), sampleEdges.toArray())
        }

        /**
         * Where the frame at [start] ends. Its CRC-16 must be right (the CRC over a frame and its
         * own CRC is 0). What follows must be another frame of the same kind, or the end: the
         * caller refuses a file with anything else there, also zeros.
         */
        private fun frameEnd(
            bytes: ByteBuffer,
            start: Int,
            header: FlacFrameHeader,
            bitsPerSample: Int,
            end: Int,
        ): Int {
            val frameEnd = FlacFrameLength(bytes, start, header, bitsPerSample, end).frameEnd()
            var crc = 0
            for (at in start until frameEnd) crc = HighBitFirstCrc.FLAC_FRAME.add(crc, bytes.get(at))
            if (crc != 0) throw TrimCutException("A damaged frame")
            return frameEnd
        }
    }
}
