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
 * - LAME's encoder delay is set to 0 when the start was cut (the leading encoder silence is gone)
 *   and its end padding to 0 when the end was cut; both stay when that side was not cut;
 * - LAME's music length and both CRCs are recomputed.
 * A VBRI header (Fraunhofer) is replaced by a Xing header of the same size, or dropped when the
 * frame is too small for one. The first kept frame may borrow bits from a cut frame (the bit
 * reservoir), so decoders play it as silence: at most one frame, about 26 ms at 44.1 kHz.
 */
class Mp3Cutter : SongCutter {

    override fun cut(source: File, target: File, range: TrimRange): CutLength {
        RandomAccessFile(source, "r").use { file ->
            val channel = file.channel
            val bytes = channel.map(FileChannel.MapMode.READ_ONLY, 0, channel.size())
            val layout = Mp3Layout.read(bytes)
            val sampleRate = layout.sampleRate.toLong()
            val samplesPerFrame = layout.samplesPerFrame.toLong()
            fun frameAt(ms: Long): Int =
                ((ms * sampleRate + 500L * samplesPerFrame) / (1000L * samplesPerFrame)).toInt()
            val startFrame = frameAt(range.startMs).coerceIn(0, layout.frameCount)
            val endFrame = (range.endMs?.let(::frameAt) ?: layout.frameCount).coerceIn(startFrame, layout.frameCount)
            val keptFrames = endFrame - startFrame
            val durationMs = layout.durationMsOf(keptFrames)
            if (durationMs < TrimRange.MIN_KEPT_MS) throw TrimTooShortException()
            val keptStart = layout.frameOffsets[startFrame]
            val keptEnd = layout.frameEnds[endFrame - 1]
            val header = layout.headerFrame?.let {
                rewriteHeaderFrame(bytes, layout, it, startFrame, endFrame)
            }
            FileOutputStream(target).use { out ->
                val output = out.channel
                copy(channel, 0, layout.leadingTagsEnd, output)
                header?.let { output.write(ByteBuffer.wrap(it)) }
                copy(channel, keptStart, keptEnd, output)
                copy(channel, layout.trailingTagsStart, channel.size().toInt(), output)
                out.flush()
                out.fd.sync()
            }
            // Each end lands on the nearest frame edge: at most half a frame away.
            return CutLength(durationMs, precisionMs = layout.durationMsOf(1) + 1)
        }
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
    private fun rewriteHeaderFrame(
        bytes: ByteBuffer,
        layout: Mp3Layout,
        headerFrame: Mp3HeaderFrame,
        startFrame: Int,
        endFrame: Int,
    ): ByteArray? {
        val frame = ByteArray(headerFrame.frameBytes)
        for (i in frame.indices) frame[i] = bytes.get(headerFrame.offset + i)
        val keptBytes = layout.frameEnds[endFrame - 1] - layout.frameOffsets[startFrame]
        val oldAudioBytes = layout.frameEnds.last() - layout.frameOffsets.first()
        val cut = Cut(
            keptFrames = endFrame - startFrame,
            removedFrames = layout.frameCount - (endFrame - startFrame),
            removedBytes = oldAudioBytes - keptBytes,
            isStartCut = startFrame > 0,
            isEndCut = endFrame < layout.frameCount,
            totalBytes = frame.size + keptBytes,
            toc = { percent ->
                val index = startFrame + percent * (endFrame - startFrame) / 100
                frame.size + layout.frameOffsets[index] - layout.frameOffsets[startFrame]
            },
            musicCrc = { crc16(bytes, layout.frameOffsets[startFrame], layout.frameEnds[endFrame - 1]) },
        )
        return when (headerFrame) {
            is Mp3HeaderFrame.Xing -> frame.also { updateXing(it, headerFrame.tagOffset, cut) }
            is Mp3HeaderFrame.Vbri -> xingFromVbri(frame, layout.firstHeader, cut)
        }
    }

    private class Cut(
        val keptFrames: Int,
        val removedFrames: Int,
        val removedBytes: Int,
        val isStartCut: Boolean,
        val isEndCut: Boolean,
        val totalBytes: Int,
        /** Byte offset (from the header frame's start) of the frame at [percent] of the song. */
        val toc: (percent: Int) -> Int,
        val musicCrc: () -> Int,
    )

    private fun updateXing(frame: ByteArray, tagOffset: Int, cut: Cut) {
        val buffer = ByteBuffer.wrap(frame).order(ByteOrder.BIG_ENDIAN)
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
            position += TOC_ENTRIES
        }
        if (flags and XING_QUALITY != 0) position += 4
        val lame = position
        if (lame + LAME_TAG_BYTES > frame.size || LAME_ENCODERS.none { matches(frame, lame, it) }) return
        val delay = ((frame[lame + 21].toInt() and 0xFF) shl 4) or ((frame[lame + 22].toInt() and 0xF0) shr 4)
        val padding = ((frame[lame + 22].toInt() and 0x0F) shl 8) or (frame[lame + 23].toInt() and 0xFF)
        val newDelay = if (cut.isStartCut) 0 else delay
        val newPadding = if (cut.isEndCut) 0 else padding
        frame[lame + 21] = (newDelay shr 4).toByte()
        frame[lame + 22] = (((newDelay and 0x0F) shl 4) or (newPadding shr 8)).toByte()
        frame[lame + 23] = newPadding.toByte()
        val musicLength = buffer.getInt(lame + 28)
        if (musicLength != 0) buffer.putInt(lame + 28, (musicLength - cut.removedBytes).coerceAtLeast(cut.totalBytes))
        buffer.putShort(lame + 32, cut.musicCrc().toShort())
        buffer.putShort(lame + 34, crc16(ByteBuffer.wrap(frame), 0, lame + 34).toShort())
    }

    /** A Xing header (frames, bytes, TOC) in place of a VBRI one, or null when it does not fit. */
    private fun xingFromVbri(frame: ByteArray, first: Mp3FrameHeader, cut: Cut): ByteArray? {
        val tagOffset = first.xingOffset
        if (tagOffset + 16 + TOC_ENTRIES > frame.size) return null
        frame.fill(0, 4, frame.size)
        // No CRC after the header: its side information is all zero (a silent frame).
        frame[1] = (frame[1].toInt() or 1).toByte()
        val buffer = ByteBuffer.wrap(frame).order(ByteOrder.BIG_ENDIAN)
        "Xing".forEachIndexed { i, c -> frame[tagOffset + i] = c.code.toByte() }
        buffer.putInt(tagOffset + 4, XING_FRAMES or XING_BYTES or XING_TOC)
        buffer.putInt(tagOffset + 8, cut.keptFrames)
        buffer.putInt(tagOffset + 12, cut.totalBytes)
        writeToc(frame, tagOffset + 16, cut)
        return frame
    }

    private fun writeToc(frame: ByteArray, at: Int, cut: Cut) {
        for (percent in 0 until TOC_ENTRIES) {
            val value = cut.toc(percent).toLong() * 256 / cut.totalBytes
            frame[at + percent] = value.coerceIn(0, 255).toByte()
        }
    }

    private fun matches(frame: ByteArray, at: Int, text: String): Boolean =
        text.indices.all { frame[at + it].toInt() == text[it].code }

    companion object {
        private const val XING_FRAMES = 1
        private const val XING_BYTES = 2
        private const val XING_TOC = 4
        private const val XING_QUALITY = 8
        private const val TOC_ENTRIES = 100

        /** The LAME tag's fixed part: up to and including its tag CRC. */
        private const val LAME_TAG_BYTES = 36

        /** Encoders that write a LAME-format tag after the Xing fields (as ffmpeg checks). */
        private val LAME_ENCODERS = listOf("LAME", "Lavf", "Lavc")

        /** CRC-16/ARC (polynomial 0x8005 reflected, start 0), as LAME uses for its tag. */
        fun crc16(bytes: ByteBuffer, from: Int, to: Int): Int {
            var crc = 0
            for (i in from until to) {
                crc = crc xor (bytes.get(i).toInt() and 0xFF)
                repeat(8) { crc = if (crc and 1 != 0) (crc ushr 1) xor 0xA001 else crc ushr 1 }
            }
            return crc and 0xFFFF
        }
    }
}
