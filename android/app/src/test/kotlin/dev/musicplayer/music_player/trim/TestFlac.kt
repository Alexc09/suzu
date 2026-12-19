package dev.musicplayer.music_player.trim

import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer

/**
 * Made-up FLAC files with uncompressed ("verbatim") frames: sample n of channel c holds
 * n + c. [samplesOf] reads such a file back without the app's own code.
 */
object TestFlac {
    const val RATE = 4000
    private const val STREAMINFO = 0
    private const val HEADER_BYTES = 4

    class Format(val channels: Int = 2, val bits: Int = 16, val isVariable: Boolean = false)

    class Read(
        val samples: List<List<Int>>,
        val blocks: List<Pair<Int, List<Byte>>>,
        private val streamInfo: ByteBuffer,
    ) {
        fun declaredSamples(): Long = streamInfo.getLong(10) and ((1L shl 36) - 1)
        fun isMd5Unknown(): Boolean = (18 until 34).all { streamInfo.get(it).toInt() == 0 }
    }

    /** A whole file: STREAMINFO, then [blocks] (type to content), then a frame per block size. */
    fun file(
        format: Format,
        blockSizes: List<Int>,
        blocks: List<Pair<Int, ByteArray>> = emptyList(),
        declared: Int = blockSizes.sum(),
    ): ByteArray {
        val out = ByteArrayOutputStream()
        out.write("fLaC".toByteArray())
        val info = ByteBuffer.allocate(34)
            .putShort(blockSizes.min().toShort()).putShort(blockSizes.max().toShort())
            .put(ByteArray(6))
            .putLong(
                (RATE.toLong() shl 44) or ((format.channels - 1L) shl 41) or
                    ((format.bits - 1L) shl 36) or declared.toLong(),
            )
            .put(ByteArray(16) { 7 }).array()
        val all = listOf(STREAMINFO to info) + blocks
        all.forEachIndexed { i, (type, content) ->
            out.write(if (i == all.lastIndex) type or 0x80 else type)
            out.write(
                byteArrayOf(
                    (content.size shr 16).toByte(),
                    (content.size shr 8).toByte(),
                    content.size.toByte(),
                ),
            )
            out.write(content)
        }
        var sample = 0
        blockSizes.forEachIndexed { i, size ->
            out.write(frame(format, if (format.isVariable) sample else i, sample, size))
            sample += size
        }
        return out.toByteArray()
    }

    private fun frame(format: Format, number: Int, firstSample: Int, size: Int): ByteArray {
        val out = ByteArrayOutputStream()
        out.write(0xFF)
        out.write(if (format.isVariable) 0xF9 else 0xF8)
        out.write(0x70) // block size in 16 bits at the end of the header, rate as in STREAMINFO
        out.write((format.channels - 1) shl 4)
        // Like a UTF-8 character, which Java writes for us (these numbers are no surrogates).
        out.write(String(Character.toChars(number)).toByteArray(Charsets.UTF_8))
        out.write((size - 1) shr 8)
        out.write(size - 1)
        out.write(crc(out.toByteArray(), 8, 0x07))
        for (channel in 0 until format.channels) {
            out.write(0x02) // a verbatim subframe
            for (n in firstSample until firstSample + size) {
                val value = n + channel
                for (shift in format.bits - 8 downTo 0 step 8) out.write(value shr shift)
            }
        }
        val crc = crc(out.toByteArray(), 16, 0x8005)
        out.write(crc shr 8)
        out.write(crc)
        return out.toByteArray()
    }

    /** Every sample of [file], per channel; fails on a wrong number or CRC. */
    fun samplesOf(file: ByteArray, format: Format): Read {
        val bytes = ByteBuffer.wrap(file)
        check(String(file, 0, 4) == "fLaC")
        var at = 4
        val blocks = ArrayList<Pair<Int, List<Byte>>>()
        do {
            val header = bytes.getInt(at)
            val size = header and 0xFFFFFF
            blocks += ((header ushr 24) and 0x7F) to file.slice(
                at + HEADER_BYTES until at + HEADER_BYTES + size,
            )
            at += HEADER_BYTES + size
        } while (header >= 0)
        val channels = List(format.channels) { ArrayList<Int>() }
        var frames = 0
        while (at < file.size) {
            val start = at
            check(
                bytes.getShort(at).toInt() and 0xFFFF == if (format.isVariable) 0xFFF9 else 0xFFF8,
            )
            val first = file[at + 4].toInt() and 0xFF
            val numberBytes =
                if (first < 0x80) 1 else Integer.numberOfLeadingZeros(first.inv() shl 24)
            val number = String(file, at + 4, numberBytes, Charsets.UTF_8).codePointAt(0)
            check(number == if (format.isVariable) channels[0].size else frames)
            at += 4 + numberBytes
            val size = (bytes.getShort(at).toInt() and 0xFFFF) + 1
            at += 3
            check(crc(file.copyOfRange(start, at), 8, 0x07) == 0)
            for (channel in channels) {
                at++
                repeat(size) {
                    var value = 0
                    repeat(format.bits / 8) {
                        value = (value shl 8) or (file[at++].toInt() and 0xFF)
                    }
                    channel += value
                }
            }
            at += 2
            check(crc(file.copyOfRange(start, at), 16, 0x8005) == 0)
            frames++
        }
        return Read(channels, blocks, ByteBuffer.wrap(blocks[0].second.toByteArray()))
    }

    /** One bit at a time, unlike the app's table. */
    private fun crc(bytes: ByteArray, bits: Int, polynomial: Int): Int {
        var crc = 0
        for (byte in bytes) for (bit in 7 downTo 0) {
            val out = (crc shr (bits - 1)) and 1
            crc = (crc shl 1) and ((1 shl bits) - 1)
            if (out != (byte.toInt() shr bit) and 1) crc = crc xor polynomial
        }
        return crc
    }
}
