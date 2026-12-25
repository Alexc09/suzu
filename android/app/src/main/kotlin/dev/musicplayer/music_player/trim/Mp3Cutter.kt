package dev.musicplayer.music_player.trim

import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.FileChannel

/**
 * Cuts an MP3 on frame boundaries without decoding or re-encoding: the ID3v2 tag at the start and
 * the ID3v1/APEv2/Lyrics3 tags at the end are copied as they are, and the Xing/Info header frame
 * (and its LAME tag) is rewritten so players show the new length:
 * - frame and byte counts lose what was cut, the seek table (TOC) is worked out again;
 * - LAME's encoder delay is set to 0 when the start was cut (the leading encoder silence is gone),
 *   or to the carrier frame below, and its end padding to 0 when the end was cut; both stay when
 *   that side was not cut;
 * - LAME's music length and both CRCs are recomputed.
 * A VBRI header (Fraunhofer) is replaced by a Xing header of the same size, or dropped when the
 * frame is too small for one. The first kept frames may borrow bits from a cut frame (the bit
 * reservoir): one silent frame with the borrowed bits then goes before them ([Mp3Reservoir]).
 * Where the bits don't fit in a frame of the song's bitrate, it has another one, so a file without a
 * header frame then gets one: players would take the length from it. For the same reason an "Info"
 * mark (one bitrate) then becomes "Xing".
 */
class Mp3Cutter : SongCutter {

    override fun cut(source: File, target: File, range: TrimRange): CutLength {
        RandomAccessFile(source, "r").use { file ->
            val channel = file.channel
            val bytes = channel.map(FileChannel.MapMode.READ_ONLY, 0, channel.size())
            val layout = Mp3Layout.read(bytes)
            val sampleRate = layout.sampleRate.toLong()
            val samplesPerFrame = layout.samplesPerFrame.toLong()
            val lame = layout.headerFrame?.let { readLame(bytes, it) }
            // Players don't play the first [hidden] samples. Less than a frame of them (all usual
            // MPEG-1 files) hardly moves the cut; at 8 kHz they are 138 ms.
            fun frameAt(ms: Long, hidden: Int): Int {
                val shift = if (hidden >= samplesPerFrame) 1000L * hidden else 0
                val samplesMs = ms * sampleRate + shift + 500L * samplesPerFrame
                return (samplesMs / (1000L * samplesPerFrame)).toInt()
            }
            val delay = lame?.delay ?: 0
            val frameCount = layout.frameCount
            var startFrame = when (range.startMs) {
                0L -> 0
                else -> frameAt(range.startMs, delay).coerceIn(0, frameCount)
            }
            var endFrame = (range.endMs?.let { frameAt(it, delay + DECODER_DELAY) } ?: frameCount)
                .coerceIn(startFrame, frameCount)
            // Both ends may have moved inwards: keep one frame more rather than refuse a 1 s part.
            // A song whose header frame is played too is shown that frame and the encoder delay
            // longer than the times here count: its last second may need two more.
            repeat(if (isHeaderPlayed(layout)) 3 else 1) {
                if (layout.durationMsOf(endFrame - startFrame) < TrimRange.MIN_KEPT_MS) {
                    if (endFrame < frameCount) endFrame++ else if (startFrame > 0) startFrame--
                }
            }
            val keptFrames = endFrame - startFrame
            val durationMs = layout.durationMsOf(keptFrames)
            if (durationMs < TrimRange.MIN_KEPT_MS) throw TrimTooShortException()
            val keptStart = layout.frameOffsets[startFrame]
            val keptEnd = layout.frameEnds[endFrame - 1]
            val carrier = Mp3Reservoir.carrierFrame(bytes, layout, startFrame, endFrame)
            val header = headerFrame(bytes, layout, startFrame, endFrame, carrier)
            // An end before the song's counts what the LAME tag hides: decoders must find the tag.
            // Up to the song's end, the cut must play as the whole song does: its header stays.
            // An end in the padding is nearer to one or the other.
            val paddingMs = 1000L * (lame?.padding ?: 0) / sampleRate
            val songEndMs = layout.durationMsOf(frameCount) - paddingMs / 2
            val isEndBeforeSongs = range.endMs != null && range.endMs < songEndMs
            val needsTag = isEndBeforeSongs && delay + DECODER_DELAY >= samplesPerFrame
            if (header != null && needsTag) dropHeaderCrc(header, layout)
            FileOutputStream(target).use { out ->
                val output = out.channel
                copy(channel, 0, layout.leadingTagsEnd, output)
                header?.let { output.write(ByteBuffer.wrap(it)) }
                carrier?.let { output.write(ByteBuffer.wrap(it)) }
                copy(channel, keptStart, keptEnd, output)
                copy(channel, layout.trailingTagsStart, channel.size().toInt(), output)
                out.flush()
                out.fd.sync()
            }
            // Each end lands on the nearest frame edge, at most half a frame away, or the part is less
            // than one frame longer than asked.
            return CutLength(
                playedMs(layout, if (carrier == null) keptFrames else keptFrames + 1, header),
                precisionMs = layout.durationMsOf(1) + 1,
                songMs = layout.durationMsOf(frameCount) - 1000L * (delay + (lame?.padding ?: 0)) / sampleRate,
            )
        }
    }

    /** What decoders play of the cut file's [frames]: less what its LAME tag leaves out. */
    private fun playedMs(layout: Mp3Layout, frames: Int, header: ByteArray?): Long {
        val samples = frames.toLong() * layout.samplesPerFrame
        val tagOffset = (layout.headerFrame as? Mp3HeaderFrame.Xing)?.tagOffset
        val lame = if (header == null || tagOffset == null) {
            null
        } else {
            val buffer = ByteBuffer.wrap(header)
            // The decoder that checks the cut (dr_mp3) looks for the tag after the CRC. LAME does
            // not leave room for a CRC there, so the decoder plays the whole header frame, silent.
            if (isTagInCrcPlace(Mp3FrameHeader.parse(buffer, 0)!!, tagOffset)) {
                return layout.durationMsOf(frames + 1)
            }
            readLame(buffer, 0, tagOffset, header.size)
        }
        // Without the tag, decoders still leave out their own delay, and add as much at the end.
        val hidden = lame?.let { it.delay + maxOf(it.padding, DECODER_DELAY) } ?: 0
        return (samples - hidden).coerceAtLeast(0) * 1000 / layout.sampleRate
    }

    /** Whether the decoder that measures songs (dr_mp3) plays the song's header frame, as silence. */
    private fun isHeaderPlayed(layout: Mp3Layout): Boolean {
        val tagOffset = (layout.headerFrame as? Mp3HeaderFrame.Xing)?.tagOffset ?: return false
        return isTagInCrcPlace(layout.firstHeader, tagOffset)
    }

    /** Whether the header frame has a CRC, but its tag where one without a CRC has it (as LAME). */
    private fun isTagInCrcPlace(header: Mp3FrameHeader, tagOffset: Int): Boolean =
        header.isCrcProtected && tagOffset == header.xingOffset

    /**
     * Makes the header [frame] one without a CRC if its tag is only found that way. Android's and
     * Media3's MP3 readers look there in any case; dr_mp3 and minimp3 go by the header.
     */
    private fun dropHeaderCrc(frame: ByteArray, layout: Mp3Layout) {
        val tagOffset = (layout.headerFrame as? Mp3HeaderFrame.Xing)?.tagOffset ?: return
        val buffer = ByteBuffer.wrap(frame)
        if (!isTagInCrcPlace(Mp3FrameHeader.parse(buffer, 0)!!, tagOffset)) return
        frame[1] = (frame[1].toInt() or 1).toByte()
        // These bytes are side information now, which is all zero in a silent frame.
        frame.fill(0, HEADER_BYTES, HEADER_BYTES + CRC_BYTES)
        val lame = readLame(buffer, 0, tagOffset, frame.size) ?: return
        writeTagCrc(frame, lame)
    }

    /** The LAME tag's last field: the CRC of the header frame up to it. */
    private fun writeTagCrc(frame: ByteArray, lame: Lame) {
        val at = lame.offset + LAME_TAG_BYTES - CRC_BYTES
        val buffer = ByteBuffer.wrap(frame)
        buffer.putShort(at, crc16(buffer, 0, at).toShort())
    }

    private fun copy(source: FileChannel, from: Int, to: Int, target: FileChannel) {
        var position = from.toLong()
        while (position < to) {
            val moved = source.transferTo(position, to - position, target)
            if (moved <= 0) throw TrimCutException("The file ended early")
            position += moved
        }
    }

    /** The header frame for the cut file, or null to leave it out. */
    private fun headerFrame(
        bytes: ByteBuffer,
        layout: Mp3Layout,
        startFrame: Int,
        endFrame: Int,
        carrier: ByteArray?,
    ): ByteArray? {
        val old = layout.headerFrame
        val first = layout.firstHeader
        val emptyXingBytes = first.xingOffset + XING_BYTES_WITH_TOC
        val frame = when {
            old is Mp3HeaderFrame.Xing -> ByteArray(old.frameBytes) { bytes.get(old.offset + it) }
            old != null && emptyXingBytes <= old.frameBytes ->
                ByteArray(old.frameBytes).also {
                    for (i in 0 until 4) it[i] = bytes.get(old.offset + i)
                }
            carrier != null && hasOtherBitrate(bytes, layout, startFrame, carrier) ->
                Mp3Reservoir.silentFrame(bytes, layout.frameOffsets[0], emptyXingBytes)
            else -> null
        } ?: return null
        val carrierBytes = carrier?.size ?: 0
        val carrierFrames = if (carrier == null) 0 else 1
        val keptFrames = endFrame - startFrame + carrierFrames
        val keptStart = layout.frameOffsets[startFrame]
        val keptBytes = layout.frameEnds[endFrame - 1] - keptStart + carrierBytes
        val oldAudioBytes = layout.frameEnds.last() - layout.frameOffsets.first()
        val cut = Cut(
            keptFrames = keptFrames,
            removedFrames = layout.frameCount - keptFrames,
            removedBytes = oldAudioBytes - keptBytes,
            isStartCut = startFrame > 0,
            isEndCut = endFrame < layout.frameCount,
            carrierSamples = carrierFrames * layout.samplesPerFrame,
            isCarrierOfOtherBitrate = carrier != null && hasOtherBitrate(bytes, layout, startFrame, carrier),
            totalBytes = frame.size + keptBytes,
            toc = { percent ->
                val index = percent * keptFrames / 100 - carrierFrames
                if (index < 0) {
                    frame.size
                } else {
                    frame.size + carrierBytes + layout.frameOffsets[startFrame + index] - keptStart
                }
            },
            musicCrc = {
                val start = carrier?.let { crc16(ByteBuffer.wrap(it), 0, it.size) } ?: 0
                crc16(bytes, keptStart, layout.frameEnds[endFrame - 1], start)
            },
        )
        if (old is Mp3HeaderFrame.Xing) {
            updateXing(frame, old.tagOffset, cut)
        } else {
            writeXing(frame, first.xingOffset, cut)
        }
        return frame
    }

    /** Whether the [carrier] has another bitrate than the frame after it. */
    private fun hasOtherBitrate(bytes: ByteBuffer, layout: Mp3Layout, startFrame: Int, carrier: ByteArray): Boolean {
        val next = Mp3FrameHeader.parse(bytes, layout.frameOffsets[startFrame])!!
        return Mp3FrameHeader.parse(ByteBuffer.wrap(carrier), 0)!!.bitrateKbps != next.bitrateKbps
    }

    private class Cut(
        val keptFrames: Int,
        val removedFrames: Int,
        val removedBytes: Int,
        val isStartCut: Boolean,
        val isEndCut: Boolean,
        /** Silent samples at the start that only carry bits (0 without a carrier frame). */
        val carrierSamples: Int,
        val isCarrierOfOtherBitrate: Boolean,
        val totalBytes: Int,
        /** Byte offset (from the header frame's start) of the frame at [percent] of the song. */
        val toc: (percent: Int) -> Int,
        val musicCrc: () -> Int,
    )

    private fun updateXing(frame: ByteArray, tagOffset: Int, cut: Cut) {
        val buffer = ByteBuffer.wrap(frame).order(ByteOrder.BIG_ENDIAN)
        // "Info" says one bitrate: with a carrier of another, Apple's decoder would stop early.
        if (cut.isCarrierOfOtherBitrate) writeXingMark(frame, tagOffset)
        val flags = buffer.getInt(tagOffset + 4)
        var position = tagOffset + 8
        if (flags and XING_FRAMES != 0) {
            // Encoders differ on whether the count includes the header frame: keep their way.
            buffer.putInt(position, (buffer.getInt(position) - cut.removedFrames).coerceAtLeast(cut.keptFrames))
            position += 4
        }
        if (flags and XING_BYTES != 0) {
            buffer.putInt(position, (buffer.getInt(position) - cut.removedBytes).coerceAtLeast(cut.totalBytes))
            position += 4
        }
        if (flags and XING_TOC != 0) {
            writeToc(frame, position, cut)
        }
        val old = readLame(buffer, 0, tagOffset, frame.size) ?: return
        val lame = old.offset
        val newDelay = if (cut.isStartCut) cut.carrierSamples else old.delay
        val newPadding = if (cut.isEndCut) 0 else old.padding
        frame[lame + 21] = (newDelay shr 4).toByte()
        frame[lame + 22] = (((newDelay and 0x0F) shl 4) or (newPadding shr 8)).toByte()
        frame[lame + 23] = newPadding.toByte()
        val musicLength = buffer.getInt(lame + 28)
        if (musicLength != 0) buffer.putInt(lame + 28, (musicLength - cut.removedBytes).coerceAtLeast(cut.totalBytes))
        buffer.putShort(lame + 32, cut.musicCrc().toShort())
        writeTagCrc(frame, old)
    }

    /** LAME's tag at [offset]: how many samples players leave out at the start and at the end. */
    private class Lame(val offset: Int, val delay: Int, val padding: Int)

    private fun readLame(bytes: ByteBuffer, header: Mp3HeaderFrame): Lame? =
        (header as? Mp3HeaderFrame.Xing)
            ?.let { readLame(bytes, it.offset, it.tagOffset, it.frameBytes) }

    /** The LAME tag after the Xing fields of the frame at [frameStart]; null without one. */
    private fun readLame(
        bytes: ByteBuffer,
        frameStart: Int,
        tagOffset: Int,
        frameBytes: Int,
    ): Lame? {
        fun byteAt(at: Int) = bytes.get(frameStart + at).toInt() and 0xFF
        val flags = byteAt(tagOffset + 7)
        var at = tagOffset + 8
        if (flags and XING_FRAMES != 0) at += 4
        if (flags and XING_BYTES != 0) at += 4
        if (flags and XING_TOC != 0) at += TOC_ENTRIES
        if (flags and XING_QUALITY != 0) at += 4
        val isLame = at + LAME_TAG_BYTES <= frameBytes &&
            LAME_ENCODERS.any { name -> name.indices.all { byteAt(at + it) == name[it].code } }
        if (!isLame) return null
        return Lame(
            at,
            delay = (byteAt(at + 21) shl 4) or (byteAt(at + 22) shr 4),
            padding = ((byteAt(at + 22) and 0x0F) shl 8) or byteAt(at + 23),
        )
    }

    /** A Xing header (frames, bytes, TOC) in [frame], which is empty after its first 4 bytes. */
    private fun writeXing(frame: ByteArray, tagOffset: Int, cut: Cut) {
        // No CRC after the header: its side information is all zero (a silent frame).
        frame[1] = (frame[1].toInt() or 1).toByte()
        val buffer = ByteBuffer.wrap(frame).order(ByteOrder.BIG_ENDIAN)
        writeXingMark(frame, tagOffset)
        buffer.putInt(tagOffset + 4, XING_FRAMES or XING_BYTES or XING_TOC)
        buffer.putInt(tagOffset + 8, cut.keptFrames)
        buffer.putInt(tagOffset + 12, cut.totalBytes)
        writeToc(frame, tagOffset + 16, cut)
    }

    private fun writeXingMark(frame: ByteArray, tagOffset: Int) {
        "Xing".forEachIndexed { i, c -> frame[tagOffset + i] = c.code.toByte() }
    }

    private fun writeToc(frame: ByteArray, at: Int, cut: Cut) {
        for (percent in 0 until TOC_ENTRIES) {
            val value = cut.toc(percent).toLong() * 256 / cut.totalBytes
            frame[at + percent] = value.coerceIn(0, 255).toByte()
        }
    }

    companion object {
        private const val HEADER_BYTES = 4
        private const val CRC_BYTES = 2
        private const val XING_FRAMES = 1
        private const val XING_BYTES = 2
        private const val XING_TOC = 4
        private const val XING_QUALITY = 8
        private const val TOC_ENTRIES = 100

        /** The mark, the flags, the frame and byte counts, and the TOC. */
        private const val XING_BYTES_WITH_TOC = 16 + TOC_ENTRIES

        /** Samples a decoder gives before the first real one; players leave them out too. */
        private const val DECODER_DELAY = 529

        /** The LAME tag's fixed part: up to and including its tag CRC. */
        private const val LAME_TAG_BYTES = 36

        /** Encoders that write a LAME-format tag after the Xing fields (as ffmpeg checks). */
        private val LAME_ENCODERS = listOf("LAME", "Lavf", "Lavc")

        /**
         * CRC-16/ARC (polynomial 0x8005 reflected, [start] 0 or the CRC of the bytes before), as
         * LAME uses for its tag.
         */
        fun crc16(bytes: ByteBuffer, from: Int, to: Int, start: Int = 0): Int {
            var crc = start
            for (i in from until to) {
                crc = crc xor (bytes.get(i).toInt() and 0xFF)
                repeat(8) { crc = if (crc and 1 != 0) (crc ushr 1) xor 0xA001 else crc ushr 1 }
            }
            return crc and 0xFFFF
        }
    }
}
