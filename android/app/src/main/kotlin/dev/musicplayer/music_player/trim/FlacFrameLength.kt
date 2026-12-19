package dev.musicplayer.music_player.trim

import java.nio.ByteBuffer

/**
 * Finds where a FLAC frame ends by reading through its packed sound (RFC 9639, section 9.2)
 * without working out the samples. Frames don't say how long they are, and their CRC alone can't
 * tell: it stays right when zeros follow the frame.
 */
internal class FlacFrameLength(
    private val bytes: ByteBuffer,
    start: Int,
    private val header: FlacFrameHeader,
    /** Bits per sample from STREAMINFO, for frames that don't say it themselves. */
    private val streamBitsPerSample: Int,
    /** Where the sound of the file ends. */
    private val end: Int,
) {
    private var bitPosition = (start + header.bytes.size) * 8L

    /** Where the frame ends, after its CRC. Throws [TrimCutException] for a frame that is not whole. */
    fun frameEnd(): Int {
        val bitsPerSample = header.bitsPerSample ?: streamBitsPerSample
        for (channel in 0 until header.channelCount) {
            skipSubframe(bitsPerSample + if (channel == header.sideChannel) 1 else 0)
        }
        val frameEnd = (bitPosition + 7) / 8 + CRC_BYTES
        if (frameEnd > end) throw TrimCutException("A cut-off frame")
        return frameEnd.toInt()
    }

    private fun skipSubframe(channelBits: Int) {
        if (read(1) != 0) throw TrimCutException("A damaged frame")
        val type = read(6)
        val wastedBits = if (read(1) == 1) readZerosAndOne() + 1 else 0
        val sampleBits = channelBits - wastedBits
        if (sampleBits <= 0) throw TrimCutException("A damaged frame")
        when (type) {
            CONSTANT -> skip(sampleBits.toLong())
            VERBATIM -> skip(sampleBits.toLong() * header.blockSize)
            in FIXED -> {
                val order = type - FIXED.first
                skip(sampleBits.toLong() * order)
                skipResidual(order)
            }
            in LINEAR -> {
                val order = type - LINEAR.first + 1
                skip(sampleBits.toLong() * order)
                val coefficientBits = read(4) + 1
                skip(SHIFT_BITS + coefficientBits.toLong() * order)
                skipResidual(order)
            }
            else -> throw TrimCutException("An unknown kind of FLAC sound")
        }
    }

    /** The differences from the predicted samples, in partitions that each have their own packing. */
    private fun skipResidual(order: Int) {
        val parameterBits = when (read(2)) {
            0 -> 4
            1 -> 5
            else -> throw TrimCutException("An unknown kind of FLAC sound")
        }
        val partitions = 1 shl read(4)
        val partitionSize = header.blockSize / partitions
        if (partitionSize * partitions != header.blockSize || partitionSize < order) {
            throw TrimCutException("A damaged frame")
        }
        val unpacked = (1 shl parameterBits) - 1
        for (partition in 0 until partitions) {
            val count = partitionSize - if (partition == 0) order else 0
            val parameter = read(parameterBits)
            if (parameter == unpacked) {
                skip(read(5).toLong() * count)
            } else {
                repeat(count) {
                    readZerosAndOne()
                    bitPosition += parameter
                }
            }
        }
    }

    private fun skip(bits: Long) {
        bitPosition += bits
    }

    private fun read(count: Int): Int {
        val value = (nextBits() ushr (Long.SIZE_BITS - count)).toInt()
        bitPosition += count
        return value
    }

    /** How many zeros come before the next one; goes past that one. */
    private fun readZerosAndOne(): Int {
        var zeros = 0
        while (true) {
            val next = nextBits()
            if (next != 0L) {
                val more = java.lang.Long.numberOfLeadingZeros(next)
                bitPosition += more + 1
                return zeros + more
            }
            val looked = Long.SIZE_BITS - (bitPosition and 7).toInt()
            zeros += looked
            bitPosition += looked
        }
    }

    /** The bits from [bitPosition] on, highest first: at least 57, then zeros. */
    private fun nextBits(): Long {
        val at = bitPosition / 8
        if (at >= end) throw TrimCutException("A cut-off frame")
        val from = at.toInt()
        var bits = 0L
        if (from + Long.SIZE_BYTES <= end) {
            bits = bytes.getLong(from)
        } else {
            for (i in 0 until Long.SIZE_BYTES) {
                val byte = if (from + i < end) bytes.get(from + i).toLong() and 0xFF else 0
                bits = (bits shl 8) or byte
            }
        }
        return bits shl (bitPosition and 7).toInt()
    }

    private companion object {
        const val CONSTANT = 0
        const val VERBATIM = 1
        val FIXED = 8..12
        val LINEAR = 32..63
        const val SHIFT_BITS = 5L
        const val CRC_BYTES = 2
    }
}
