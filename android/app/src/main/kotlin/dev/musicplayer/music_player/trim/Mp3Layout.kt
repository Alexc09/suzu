package dev.musicplayer.music_player.trim

import java.nio.ByteBuffer

/** The file is not an MP3 the cutter can handle (no frames, free format, a changing stream). */
open class TrimCutException(message: String) : Exception(message)

/** Less than [TrimRange.MIN_KEPT_MS] would be kept. */
class TrimTooShortException : TrimCutException("Less than 1 s would be kept")

/** Where a Xing/Info or VBRI header frame sits and what it holds. */
sealed class Mp3HeaderFrame {
    abstract val offset: Int
    abstract val frameBytes: Int

    /** A Xing ("VBR") or Info ("CBR") tag at [tagOffset] (from the frame start), maybe with a LAME tag. */
    data class Xing(override val offset: Int, override val frameBytes: Int, val tagOffset: Int) : Mp3HeaderFrame()

    /** Fraunhofer's VBRI tag (always 32 bytes after the side information of MPEG-1). */
    data class Vbri(override val offset: Int, override val frameBytes: Int) : Mp3HeaderFrame()
}

/**
 * The parts of an MP3 file: ID3v2 tags at the start, an optional Xing/Info/VBRI header frame,
 * the audio frames, then ID3v1, APEv2 and Lyrics3 tags at the end. Byte offsets are into the
 * whole file.
 */
class Mp3Layout(
    /** End of the ID3v2 tag(s) at the start (0 when there are none). */
    val leadingTagsEnd: Int,
    val headerFrame: Mp3HeaderFrame?,
    /** Start offset of each audio frame (the header frame not included). */
    val frameOffsets: IntArray,
    /** End offset of each audio frame. */
    val frameEnds: IntArray,
    /** Where the tags at the end start (the file length when there are none). */
    val trailingTagsStart: Int,
    val firstHeader: Mp3FrameHeader,
) {
    val frameCount: Int get() = frameOffsets.size
    val sampleRate: Int get() = firstHeader.sampleRate
    val samplesPerFrame: Int get() = firstHeader.samplesPerFrame

    fun durationMsOf(frames: Int): Long = frames.toLong() * samplesPerFrame * 1000 / sampleRate

    companion object {
        /** Reads the layout of the MP3 in [bytes] (the whole file). Throws [TrimCutException]. */
        fun read(bytes: ByteBuffer): Mp3Layout {
            val leadingEnd = leadingTagsEnd(bytes)
            val trailingStart = trailingTagsStart(bytes, leadingEnd)
            val offsets = IntList()
            val ends = IntList()
            var position = findFrame(bytes, leadingEnd, trailingStart, null)
                ?: throw TrimCutException("No MPEG audio frames")
            val first = Mp3FrameHeader.parse(bytes, position)!!
            var headerFrame: Mp3HeaderFrame? = headerFrameAt(bytes, position, first)
            if (headerFrame != null) position += first.frameBytes
            while (position < trailingStart) {
                val header = Mp3FrameHeader.parse(bytes, position)
                if (header != null && header.isSameStreamAs(first) && position + header.frameBytes <= trailingStart) {
                    offsets.add(position)
                    ends.add(position + header.frameBytes)
                    position += header.frameBytes
                    continue
                }
                // Junk between frames (or a cut-off last frame): find the next real frame.
                val next = findFrame(bytes, position + 1, trailingStart, first)
                if (hasOtherStream(bytes, position, next ?: trailingStart, trailingStart, first)) {
                    throw TrimCutException("The sample rate or MPEG version changes inside the file")
                }
                position = next ?: break
            }
            if (offsets.size == 0) throw TrimCutException("No MPEG audio frames after the header frame")
            if (headerFrame != null && headerFrame.offset + headerFrame.frameBytes > offsets[0]) headerFrame = null
            return Mp3Layout(leadingEnd, headerFrame, offsets.toArray(), ends.toArray(), trailingStart, first)
        }

        /**
         * Whether frames of another stream than [first] stand from [from] to [to] (such as two
         * songs of other sample rates joined). Skipping them as junk would lose their sound. One
         * frame is enough right at [from]; after that two in a row, as junk can look like one.
         */
        private fun hasOtherStream(bytes: ByteBuffer, from: Int, to: Int, end: Int, first: Mp3FrameHeader): Boolean {
            val header = Mp3FrameHeader.parse(bytes, from)
            if (header != null && !header.isSameStreamAs(first)) {
                val next = from + header.frameBytes
                if (next == end || Mp3FrameHeader.parse(bytes, next) != null) return true
            }
            return (from + 1 until to).any { position ->
                val other = Mp3FrameHeader.parse(bytes, position)
                other != null && !other.isSameStreamAs(first) &&
                    position + other.frameBytes < end &&
                    Mp3FrameHeader.parse(bytes, position + other.frameBytes)?.isSameStreamAs(other) == true
            }
        }

        private fun ascii(bytes: ByteBuffer, at: Int, text: String): Boolean {
            if (at < 0 || at + text.length > bytes.limit()) return false
            return text.indices.all { bytes.get(at + it).toInt() == text[it].code }
        }

        /** Where the ID3v2 tags at the start end (0 without one). */
        fun leadingTagsEnd(bytes: ByteBuffer): Int {
            var position = 0
            // Some files carry more than one ID3v2 tag in a row.
            while (ascii(bytes, position, "ID3") && position + ID3_HEADER_BYTES <= bytes.limit()) {
                position += id3TagBytes(bytes, position)
            }
            return position.coerceAtMost(bytes.limit())
        }

        /** How long an ID3v2 header is; its last 4 bytes give the tag's size. */
        const val ID3_HEADER_BYTES = 10

        /** The whole length (header, body, footer) of the ID3v2 tag whose header is at [at]. */
        fun id3TagBytes(bytes: ByteBuffer, at: Int): Int {
            val flags = bytes.get(at + 5).toInt()
            var size = 0
            for (i in 6..9) size = (size shl 7) or (bytes.get(at + i).toInt() and 0x7F)
            val hasFooter = flags and 0x10 != 0
            return ID3_HEADER_BYTES + size + if (hasFooter) ID3_HEADER_BYTES else 0
        }

        /** Where the ID3v1, APEv2 and Lyrics3 tags at the end start, not before [floor]. */
        fun trailingTagsStart(bytes: ByteBuffer, floor: Int): Int {
            var end = bytes.limit()
            if (end - floor >= 128 && ascii(bytes, end - 128, "TAG")) end -= 128
            while (true) {
                end = when {
                    end - floor >= 32 && ascii(bytes, end - 32, "APETAGEX") -> {
                        val footer = end - 32
                        val size = bytes.order(java.nio.ByteOrder.LITTLE_ENDIAN).getInt(footer + 12)
                        val flags = bytes.getInt(footer + 20)
                        bytes.order(java.nio.ByteOrder.BIG_ENDIAN)
                        val hasHeader = flags and (1 shl 31) != 0
                        val start = end - size - if (hasHeader) 32 else 0
                        if (size < 32 || start < floor) return end
                        start
                    }
                    end - floor >= 15 && ascii(bytes, end - 9, "LYRICS200") -> {
                        val digits = (0 until 6).map { bytes.get(end - 15 + it).toInt().toChar() }.joinToString("")
                        // Six digits only: "-00015" is a number too, and would keep this loop here for ever.
                        if (!digits.all { it in '0'..'9' }) return end
                        val size = digits.toInt()
                        val start = end - 15 - size
                        if (start < floor || !ascii(bytes, start, "LYRICSBEGIN")) return end
                        start
                    }
                    else -> return end
                }
            }
        }

        /**
         * The first offset from [from] holding a frame header (of the same stream as [like], when
         * given) that is followed by another such header or the end of the audio, so a stray 0xFF
         * byte in a tag or junk is not taken for a frame.
         */
        private fun findFrame(bytes: ByteBuffer, from: Int, end: Int, like: Mp3FrameHeader?): Int? {
            var position = from
            while (position + 4 <= end) {
                val header = Mp3FrameHeader.parse(bytes, position)
                if (header != null && (like == null || header.isSameStreamAs(like))) {
                    val next = position + header.frameBytes
                    if (next == end) return position
                    if (next < end) {
                        val following = Mp3FrameHeader.parse(bytes, next)
                        if (following != null && following.isSameStreamAs(header)) return position
                    }
                }
                position++
            }
            return null
        }

        private fun headerFrameAt(bytes: ByteBuffer, offset: Int, header: Mp3FrameHeader): Mp3HeaderFrame? {
            // LAME writes the Info frame without CRC; look after the CRC too for other encoders.
            for (tagOffset in listOf(header.xingOffset, header.xingOffset + 2)) {
                if (tagOffset + 8 > header.frameBytes) continue
                if (ascii(bytes, offset + tagOffset, "Xing") || ascii(bytes, offset + tagOffset, "Info")) {
                    return Mp3HeaderFrame.Xing(offset, header.frameBytes, tagOffset)
                }
            }
            if (VBRI_OFFSET + 4 <= header.frameBytes && ascii(bytes, offset + VBRI_OFFSET, "VBRI")) {
                return Mp3HeaderFrame.Vbri(offset, header.frameBytes)
            }
            return null
        }

        const val VBRI_OFFSET = 36
    }
}
