package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.trim.OggCodec
import dev.musicplayer.music_player.trim.OggPage
import dev.musicplayer.music_player.trim.OggPageFields
import dev.musicplayer.music_player.trim.TrimCutException
import java.io.RandomAccessFile
import java.nio.ByteBuffer

/**
 * The pages of an Ogg [file] that hold sound. Longer tags need more pages in front, and then every later page gets a new
 * number and checksum: nothing else of it may change. Has one page in memory at a time.
 */
internal class OggSound private constructor(private val file: RandomAccessFile) {
    private class Page(val fields: OggPage, val body: ByteBuffer) {
        val isLast get() = fields.flags and OggPageFields.FLAG_LAST != 0

        /** All but its number and checksum. */
        fun isSameAs(other: Page) = fields.flags == other.fields.flags && fields.granule == other.fields.granule &&
            fields.serial == other.fields.serial && fields.segments.contentEquals(other.fields.segments) && body == other.body
    }

    private var position = 0L
    private var pagesRead = 0

    /** The next page, whole and with the number that follows. The file must end behind its last page, and not before. */
    private fun next(): Page {
        val fixed = bytesAt(position, OggPageFields.FIXED_BYTES)
        val segmentCount = fixed[OggPageFields.SEGMENT_COUNT_OFFSET].toInt() and 0xFF
        val headerBytes = OggPageFields.FIXED_BYTES + segmentCount
        val header = bytesAt(position, headerBytes)
        val bodyBytes = (OggPageFields.FIXED_BYTES until headerBytes).sumOf { header[it].toInt() and 0xFF }
        val bytes = ByteBuffer.wrap(bytesAt(position, headerBytes + bodyBytes))
        val page = Page(OggPage.read(bytes, 0), bytes.position(headerBytes) as ByteBuffer)
        if (page.fields.sequence != pagesRead) throw TrimCutException("Page $pagesRead has the number ${page.fields.sequence}")
        pagesRead++
        position += bytes.limit()
        if (page.isLast != (position == file.length())) throw TrimCutException("The last page is not at the file's end")
        return page
    }

    /** Goes behind the pages of the codec's headers, the tags among them, and returns the first of all pages. */
    private fun skipHeaders(): Page {
        val first = next()
        var packetsLeft = OggCodec.headerPacketCount(ByteArray(first.body.remaining()).also { first.body.duplicate().get(it) })
        var page = first
        while (true) {
            packetsLeft -= page.fields.segments.count { it < OggPageFields.FULL_SEGMENT }
            if (packetsLeft <= 0) break
            page = next()
        }
        // Sound on a page with the tags would not be compared. Ogg does not allow it (RFC 7845, section 3).
        if (packetsLeft < 0 || page.fields.segments.last() == OggPageFields.FULL_SEGMENT) throw TrimCutException("Sound on the tags' page")
        return first
    }

    private fun bytesAt(position: Long, count: Int): ByteArray {
        if (position + count > file.length()) throw TrimCutException("The last page is cut off")
        file.seek(position)
        return ByteArray(count).also(file::readFully)
    }

    companion object {
        /** Whether both are whole Ogg files with the same first page, which says how the sound begins, and the same sound. */
        fun isSame(song: RandomAccessFile, tagged: RandomAccessFile): Boolean = try {
            val (one, other) = OggSound(song) to OggSound(tagged)
            one.skipHeaders().isSameAs(other.skipHeaders()) && hasSameRest(one, other)
        } catch (e: TrimCutException) {
            false
        }

        private fun hasSameRest(one: OggSound, other: OggSound): Boolean {
            while (true) {
                val page = one.next()
                if (!page.isSameAs(other.next())) return false
                if (page.isLast) return true
            }
        }
    }
}
