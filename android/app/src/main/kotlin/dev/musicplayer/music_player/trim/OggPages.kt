package dev.musicplayer.music_player.trim

import java.io.ByteArrayOutputStream
import java.io.OutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** The fields of an Ogg page's header (RFC 3533, section 6). */
internal object OggPageFields {
    const val MARK = "OggS"
    const val FLAGS_OFFSET = 5
    const val GRANULE_OFFSET = 6
    const val SERIAL_OFFSET = 14
    const val SEQUENCE_OFFSET = 18
    const val CRC_OFFSET = 22
    const val SEGMENT_COUNT_OFFSET = 26
    const val FIXED_BYTES = 27
    const val MAX_SEGMENTS = 255

    /** A segment of this size goes on in the next one; a smaller one ends its packet. */
    const val FULL_SEGMENT = 255

    const val FLAG_CONTINUED = 1
    const val FLAG_FIRST = 2
    const val FLAG_LAST = 4
}

/** One page of an Ogg file, with the right checksum. Offsets are into the whole file. */
internal class OggPage private constructor(
    val flags: Int,
    /** The time at the end of the last packet that ends here, in samples; -1 when none does. */
    val granule: Long,
    val serial: Int,
    val sequence: Int,
    val segments: IntArray,
    val bodyStart: Int,
    val end: Int,
) {
    companion object {
        /** Throws [TrimCutException] when no whole, undamaged page starts at [at]. */
        fun read(bytes: ByteBuffer, at: Int): OggPage {
            val fixedEnd = at + OggPageFields.FIXED_BYTES
            val mark = OggPageFields.MARK
            if (fixedEnd > bytes.limit() ||
                mark.indices.any { bytes.get(at + it).toInt() != mark[it].code } ||
                bytes.get(at + mark.length).toInt() != 0
            ) {
                throw TrimCutException("No Ogg page at $at")
            }
            val segmentCount = bytes.get(at + OggPageFields.SEGMENT_COUNT_OFFSET).toInt() and 0xFF
            val bodyStart = fixedEnd + segmentCount
            if (bodyStart > bytes.limit()) throw TrimCutException("The last page is cut off")
            val segments = IntArray(segmentCount) { bytes.get(fixedEnd + it).toInt() and 0xFF }
            val end = bodyStart + segments.sum()
            if (end > bytes.limit()) throw TrimCutException("The last page is cut off")
            val page = ByteBuffer.wrap(bytes.copyOf(at, end)).order(ByteOrder.LITTLE_ENDIAN)
            val crc = page.getInt(OggPageFields.CRC_OFFSET)
            if (crcOf(page.array()) != crc) throw TrimCutException("A damaged page at $at")
            return OggPage(
                flags = page.get(OggPageFields.FLAGS_OFFSET).toInt(),
                granule = page.getLong(OggPageFields.GRANULE_OFFSET),
                serial = page.getInt(OggPageFields.SERIAL_OFFSET),
                sequence = page.getInt(OggPageFields.SEQUENCE_OFFSET),
                segments = segments,
                bodyStart = bodyStart,
                end = end,
            )
        }

        /** Works out the checksum of the whole page in [page] and writes it there. */
        fun writeCrc(page: ByteArray) {
            ByteBuffer.wrap(page).order(ByteOrder.LITTLE_ENDIAN).putInt(
                OggPageFields.CRC_OFFSET, crcOf(page),
            )
        }

        private fun crcOf(page: ByteArray): Int {
            var crc = 0
            for (i in page.indices) {
                val isCrcField =
                    i in OggPageFields.CRC_OFFSET until OggPageFields.CRC_OFFSET + Int.SIZE_BYTES
                crc = HighBitFirstCrc.OGG_PAGE.add(crc, if (isCrcField) 0 else page[i])
            }
            return crc
        }
    }
}

/**
 * Puts packets into new pages of up to [samplesPerPage] samples (a short page keeps seeking exact;
 * with at least 1 s of sound there are always two pages or more, so the first is never the last).
 */
internal class OggPageWriter(
    private val out: OutputStream,
    private val serial: Int,
    private var sequence: Int,
    private val samplesPerPage: Long,
) {
    private val segments = ByteArrayOutputStream()
    private val body = ByteArrayOutputStream()
    private var granule = 0L
    private var granuleBefore = 0L

    /** Adds [packet], whose last sample is at [granuleAfter]. */
    fun add(packet: ByteArray, granuleAfter: Long, isLast: Boolean) {
        val needed = packet.size / OggPageFields.FULL_SEGMENT + 1
        if (needed > OggPageFields.MAX_SEGMENTS) {
            throw TrimCutException("A packet too big for one page")
        }
        if (segments.size() + needed > OggPageFields.MAX_SEGMENTS) writePage(isLast = false)
        repeat(needed - 1) { segments.write(OggPageFields.FULL_SEGMENT) }
        segments.write(packet.size % OggPageFields.FULL_SEGMENT)
        body.write(packet)
        granule = granuleAfter
        if (isLast || granule - granuleBefore >= samplesPerPage) writePage(isLast)
    }

    private fun writePage(isLast: Boolean) {
        val page = ByteBuffer.allocate(OggPageFields.FIXED_BYTES + segments.size() + body.size())
            .order(ByteOrder.LITTLE_ENDIAN)
            .put(OggPageFields.MARK.toByteArray(Charsets.US_ASCII))
            .put(0)
            .put(flagsOf(isLast).toByte())
            .putLong(granule)
            .putInt(serial)
            .putInt(sequence++)
            .putInt(0) // the checksum, written below
            .put(segments.size().toByte())
            .put(segments.toByteArray())
            .put(body.toByteArray())
            .array()
        OggPage.writeCrc(page)
        out.write(page)
        segments.reset()
        body.reset()
        granuleBefore = granule
    }

    private fun flagsOf(isLast: Boolean): Int {
        val first = if (sequence == 0) OggPageFields.FLAG_FIRST else 0
        return if (isLast) first or OggPageFields.FLAG_LAST else first
    }
}
