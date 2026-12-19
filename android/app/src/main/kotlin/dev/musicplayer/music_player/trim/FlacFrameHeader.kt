package dev.musicplayer.music_player.trim

import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer

/** One FLAC frame's header (RFC 9639, section 9.1), as far as cutting needs it. */
class FlacFrameHeader private constructor(
    /** Whether [number] counts samples (variable block size) and not frames (fixed). */
    val isVariable: Boolean,
    /** Samples per channel in this frame. */
    val blockSize: Int,
    val number: Long,
    private val numberBytes: Int,
    /** The whole header with its CRC-8. */
    val bytes: ByteArray,
) {
    private val channelCode get() = (bytes[CHANNELS_OFFSET].toInt() and 0xFF) shr 4

    val channelCount: Int get() = if (channelCode < LEFT_AND_SIDE) channelCode + 1 else 2

    /** The channel that holds the difference of two, with one bit more per sample; null without. */
    val sideChannel: Int? get() = when {
        channelCode < LEFT_AND_SIDE -> null
        channelCode == SIDE_AND_RIGHT -> 0
        else -> 1
    }

    /** Null when the frame leaves it to STREAMINFO. */
    val bitsPerSample: Int? get() = when ((bytes[CHANNELS_OFFSET].toInt() shr 1) and 7) {
        1 -> 8
        2 -> 12
        4 -> 16
        5 -> 20
        6 -> 24
        7 -> 32
        else -> null
    }

    /** The same header with another frame or sample number, and its CRC-8 worked out again. */
    fun withNumber(newNumber: Long): ByteArray {
        val out = ByteArrayOutputStream(bytes.size + MAX_NUMBER_BYTES)
        out.write(bytes, 0, NUMBER_OFFSET)
        out.write(encodeNumber(newNumber))
        val afterNumber = NUMBER_OFFSET + numberBytes
        out.write(bytes, afterNumber, bytes.size - CRC_BYTES - afterNumber)
        out.write(HighBitFirstCrc.FLAC_HEADER.of(out.toByteArray()))
        return out.toByteArray()
    }

    companion object {
        private const val CHANNELS_OFFSET = 3
        private const val NUMBER_OFFSET = 4
        private const val MAX_NUMBER_BYTES = 7
        private const val CRC_BYTES = 1
        private const val SYNC_FIXED = 0xFFF8
        private const val SYNC_VARIABLE = 0xFFF9
        private const val LEFT_AND_SIDE = 8
        private const val SIDE_AND_RIGHT = 9
        private const val MAX_CHANNEL_CODE = 10
        private const val INVALID_RATE_CODE = 15
        private const val RESERVED_SAMPLE_SIZE_CODE = 3

        /** The header at [at], or null when there is none (or its CRC-8 is wrong). */
        fun parse(bytes: ByteBuffer, at: Int, end: Int): FlacFrameHeader? {
            fun byteAt(offset: Int) = bytes.get(at + offset).toInt() and 0xFF
            if (at + NUMBER_OFFSET + 1 > end) return null
            val sync = (byteAt(0) shl 8) or byteAt(1)
            if (sync != SYNC_FIXED && sync != SYNC_VARIABLE) return null
            val blockSizeCode = byteAt(2) shr 4
            val rateCode = byteAt(2) and 0x0F
            val isReservedBitSet = byteAt(3) and 1 != 0
            if (blockSizeCode == 0 || rateCode == INVALID_RATE_CODE ||
                byteAt(3) shr 4 > MAX_CHANNEL_CODE || isReservedBitSet ||
                (byteAt(3) shr 1) and 7 == RESERVED_SAMPLE_SIZE_CODE
            ) {
                return null
            }
            val numberBytes = numberBytesFor(byteAt(NUMBER_OFFSET)) ?: return null
            val blockSizeBytes = when (blockSizeCode) {
                6 -> 1
                7 -> 2
                else -> 0
            }
            val rateBytes = when (rateCode) {
                12 -> 1
                13, 14 -> 2
                else -> 0
            }
            val afterNumber = NUMBER_OFFSET + numberBytes
            val length = afterNumber + blockSizeBytes + rateBytes + CRC_BYTES
            if (at + length > end) return null
            val header = ByteArray(length) { bytes.get(at + it) }
            // Over the header and its own CRC, a right CRC gives 0.
            if (HighBitFirstCrc.FLAC_HEADER.of(header) != 0) return null
            val blockSize = when (blockSizeCode) {
                1 -> 192
                in 2..5 -> 576 shl (blockSizeCode - 2)
                6 -> byteAt(afterNumber) + 1
                7 -> ((byteAt(afterNumber) shl 8) or byteAt(afterNumber + 1)) + 1
                else -> 256 shl (blockSizeCode - 8)
            }
            val number = decodeNumber(header, numberBytes) ?: return null
            return FlacFrameHeader(sync == SYNC_VARIABLE, blockSize, number, numberBytes, header)
        }

        /** The number is written like a UTF-8 character, but up to 36 bits (7 bytes) long. */
        private fun numberBytesFor(firstByte: Int): Int? {
            val leadingOnes = Integer.numberOfLeadingZeros(firstByte.inv() shl 24)
            return when (leadingOnes) {
                0 -> 1
                in 2..MAX_NUMBER_BYTES -> leadingOnes
                else -> null
            }
        }

        private fun decodeNumber(header: ByteArray, count: Int): Long? {
            val first = header[NUMBER_OFFSET].toInt() and 0xFF
            if (count == 1) return first.toLong()
            var number = (first and (0x7F shr count)).toLong()
            for (i in 1 until count) {
                val next = header[NUMBER_OFFSET + i].toInt() and 0xFF
                if (next shr 6 != 2) return null
                number = (number shl 6) or (next and 0x3F).toLong()
            }
            return number
        }

        private fun encodeNumber(number: Long): ByteArray {
            if (number < 0x80) return byteArrayOf(number.toByte())
            // Each byte after the first holds 6 bits, the first one what its leading ones leave.
            val count = (2..MAX_NUMBER_BYTES).first { number < 1L shl (it * 5 + 1) }
            val leadingOnes = (0xFF00 shr count) and 0xFF
            return ByteArray(count) { i ->
                val bits = number shr (6 * (count - 1 - i))
                val value = bits.toInt()
                (if (i == 0) leadingOnes or value else 0x80 or (value and 0x3F)).toByte()
            }
        }
    }
}
