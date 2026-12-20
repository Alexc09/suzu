package dev.musicplayer.music_player.trim

import java.nio.ByteBuffer

/**
 * The bit reservoir of MPEG Layer III: a frame's sound may begin in the frames before it, up to 511
 * bytes back (255 in MPEG-2). After a cut at the start, the first kept frames can need bytes of
 * frames that are gone, and decoders then leave those frames out or play them as silence.
 */
internal object Mp3Reservoir {
    /**
     * How much of the start may stay silent that way. At 128 kbps and more it is at most two
     * frames, 52 ms. Small frames reach back over many more: 8 frames, 0.2 s, at 32 kbps.
     */
    private const val LONGEST_SILENT_START_MS = 60

    private const val HEADER_BYTES = 4
    private const val CRC_BYTES = 2

    /**
     * A silent frame to put before [startFrame] that carries the bytes the kept frames need from
     * the frames before it, so that all of them can be decoded. Null when no more than
     * [LONGEST_SILENT_START_MS] is silent without it.
     */
    fun carrierFrame(
        bytes: ByteBuffer,
        layout: Mp3Layout,
        startFrame: Int,
        endFrame: Int,
    ): ByteArray? {
        if (startFrame == 0 || layout.firstHeader.layer != 3) return null
        var bytesBefore = 0
        var borrowedBytes = 0
        var silentFrames = 0
        for (index in startFrame until endFrame) {
            if (bytesBefore >= longestReach(layout.firstHeader)) break
            val missing = reachBack(bytes, layout.frameOffsets[index]) - bytesBefore
            if (missing > 0) silentFrames++
            borrowedBytes = maxOf(borrowedBytes, missing)
            bytesBefore += layout.frameEnds[index] - soundStart(bytes, layout.frameOffsets[index])
        }
        if (layout.durationMsOf(silentFrames) <= LONGEST_SILENT_START_MS) return null
        val borrowed = soundBefore(bytes, layout, startFrame, borrowedBytes)
        val offset = layout.frameOffsets[startFrame]
        val soundStart = Mp3FrameHeader.parse(bytes, offset)!!.xingOffset
        val frame = silentFrame(bytes, offset, soundStart + borrowed.size) ?: return null
        // The next frame counts back from its own start, so the bytes go at the end.
        borrowed.copyInto(frame, frame.size - borrowed.size)
        return frame
    }

    /**
     * An empty frame like the one at [offset], without its CRC, in the lowest bitrate that gives
     * it [neededBytes] or more. Its side information is all zero, so it plays as silence.
     */
    fun silentFrame(bytes: ByteBuffer, offset: Int, neededBytes: Int): ByteArray? {
        val header = ByteArray(HEADER_BYTES) { bytes.get(offset + it) }
        header[1] = (header[1].toInt() or 1).toByte()
        for (bitrateIndex in 1..14) {
            header[2] = ((header[2].toInt() and 0x0C) or (bitrateIndex shl 4)).toByte()
            val size = Mp3FrameHeader.parse(ByteBuffer.wrap(header), 0)!!.frameBytes
            if (size >= neededBytes) return header.copyOf(size)
        }
        return null
    }

    /** The last [count] bytes of sound data before [startFrame], or all there are. */
    private fun soundBefore(
        bytes: ByteBuffer,
        layout: Mp3Layout,
        startFrame: Int,
        count: Int,
    ): ByteArray {
        val sound = ByteArray(count)
        var free = count
        var index = startFrame
        while (free > 0 && index > 0) {
            index--
            val end = layout.frameEnds[index]
            val taken = minOf(free, end - soundStart(bytes, layout.frameOffsets[index]))
            for (i in 1..taken) sound[free - i] = bytes.get(end - i)
            free -= maxOf(taken, 0)
        }
        return sound.copyOfRange(free, count)
    }

    /** Where the frame's sound data starts: after its header, CRC and side information. */
    private fun soundStart(bytes: ByteBuffer, offset: Int): Int {
        val header = Mp3FrameHeader.parse(bytes, offset)!!
        return offset + header.xingOffset + if (header.isCrcProtected) CRC_BYTES else 0
    }

    /** How many bytes before its own the frame's sound begins: first in the side information. */
    private fun reachBack(bytes: ByteBuffer, offset: Int): Int {
        val header = Mp3FrameHeader.parse(bytes, offset)!!
        val side = offset + HEADER_BYTES + if (header.isCrcProtected) CRC_BYTES else 0
        val first = bytes.get(side).toInt() and 0xFF
        // 9 bits in MPEG-1, 8 in MPEG-2 and 2.5.
        if (header.version != 1) return first
        return (first shl 1) or ((bytes.get(side + 1).toInt() and 0xFF) shr 7)
    }

    private fun longestReach(header: Mp3FrameHeader): Int = if (header.version == 1) 511 else 255
}
