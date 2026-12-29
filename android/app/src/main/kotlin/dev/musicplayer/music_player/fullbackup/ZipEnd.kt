package dev.musicplayer.music_player.fullbackup

import java.nio.ByteBuffer
import java.nio.channels.SeekableByteChannel

/**
 * The end of a zip, which says where its list of files is. Read strictly: the list must end exactly
 * where the end starts, and the end's comment exactly where the zip ends.
 */
internal class ZipEnd(val listOffset: Long, val listBytes: Long, val entryCount: Long) {
    companion object {
        private const val END_SIGNATURE = 0x06054b50
        private const val END_BYTES = 22
        private const val MAX_COMMENT_BYTES = 0xFFFF
        private const val ZIP64_LOCATOR_SIGNATURE = 0x07064b50
        private const val ZIP64_LOCATOR_BYTES = 20
        private const val ZIP64_END_SIGNATURE = 0x06064b50
        private const val ZIP64_END_BYTES = 56

        /** The Zip64 end's own size field leaves out its first two fields. */
        private const val ZIP64_BYTES_NOT_COUNTED = 12

        /** What every zip starts with, but for one with bytes in front, which this app never makes. */
        private const val FIRST_BYTES = 0x4b50

        fun find(zip: SeekableByteChannel, zipBytes: Long): ZipEnd {
            val tailBytes = minOf(zipBytes, (END_BYTES + MAX_COMMENT_BYTES).toLong()).toInt()
            val tail = zip.bytesAt(zipBytes - tailBytes, tailBytes)
            val at = (tailBytes - END_BYTES downTo 0).firstOrNull { isEnd(tail, it) } ?: throw noEnd(zip, zipBytes)
            val endOffset = zipBytes - tailBytes + at
            // The disk that holds this end, and the one where the list starts.
            if (tail.unsignedShort(at + 4).isOtherDisk() || tail.unsignedShort(at + 6).isOtherDisk()) {
                throw damagedZip("The zip has several parts")
            }
            val entryCount = tail.unsignedShort(at + 10)
            if (tail.unsignedShort(at + 8) != entryCount) throw damagedZip("The zip has several parts")
            val short = ZipEnd(
                listOffset = tail.unsignedInt(at + 16),
                listBytes = tail.unsignedInt(at + 12),
                entryCount = entryCount.toLong(),
            )
            val zip64Offset = zip64EndOffset(zip, endOffset)
                ?: return short.also { it.requireListEndsAt(endOffset) }
            return zip64End(zip, zip64Offset).also {
                it.requireSameAs(short)
                it.requireListEndsAt(zip64Offset)
            }
        }

        private fun Int.isOtherDisk() = this != 0 && this != IN_ZIP64_SHORT

        private fun isEnd(tail: ByteBuffer, at: Int): Boolean =
            tail.getInt(at) == END_SIGNATURE && at + END_BYTES + tail.unsignedShort(at + 20) == tail.limit()

        private fun noEnd(zip: SeekableByteChannel, zipBytes: Long): UnreadableZipException {
            val startsLikeZip = zipBytes >= 2 && zip.bytesAt(0, 2).unsignedShort(0) == FIRST_BYTES
            return if (startsLikeZip) {
                damagedZip("The zip is cut off")
            } else {
                UnreadableZipException(ZipProblem.NOT_A_ZIP, "Not a zip")
            }
        }

        /** Null for a zip without a Zip64 end. */
        private fun zip64EndOffset(zip: SeekableByteChannel, endOffset: Long): Long? {
            val locatorOffset = endOffset - ZIP64_LOCATOR_BYTES
            if (locatorOffset < 0) return null
            val locator = zip.bytesAt(locatorOffset, ZIP64_LOCATOR_BYTES)
            if (locator.getInt(0) != ZIP64_LOCATOR_SIGNATURE) return null
            val offset = locator.getLong(8)
            if (offset < 0 || offset > locatorOffset - ZIP64_END_BYTES) throw damagedZip("The Zip64 end is outside the zip")
            val sizeInZip = zip.bytesAt(offset, ZIP64_END_BYTES).getLong(4)
            if (sizeInZip != locatorOffset - offset - ZIP64_BYTES_NOT_COUNTED) throw damagedZip("The Zip64 end has a wrong size")
            return offset
        }

        private fun zip64End(zip: SeekableByteChannel, offset: Long): ZipEnd {
            val end = zip.bytesAt(offset, ZIP64_END_BYTES)
            if (end.getInt(0) != ZIP64_END_SIGNATURE) throw damagedZip("The Zip64 end is missing")
            val hasOneDisk = end.getInt(16) == 0 && end.getInt(20) == 0 && end.getLong(24) == end.getLong(32)
            if (!hasOneDisk) throw damagedZip("The zip has several parts")
            return ZipEnd(listOffset = end.getLong(48), listBytes = end.getLong(40), entryCount = end.getLong(32))
        }
    }

    /** Two ends that differ would show different files to different programs. */
    private fun requireSameAs(short: ZipEnd) {
        val isSame = (short.entryCount == IN_ZIP64_SHORT.toLong() || short.entryCount == entryCount) &&
            (short.listBytes == IN_ZIP64_INT || short.listBytes == listBytes) &&
            (short.listOffset == IN_ZIP64_INT || short.listOffset == listOffset)
        if (!isSame) throw damagedZip("The zip has two different ends")
    }

    private fun requireListEndsAt(offset: Long) {
        val fits = entryCount >= 0 && listBytes in 0..offset && listOffset == offset - listBytes
        if (!fits) throw damagedZip("The list of files is not where the zip says")
    }
}
