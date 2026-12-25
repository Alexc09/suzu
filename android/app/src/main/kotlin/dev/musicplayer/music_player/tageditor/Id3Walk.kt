package dev.musicplayer.music_player.tageditor

import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/** The tag holds more than TagLib can be given ([Id3Walk]). */
internal class UnsafeId3 : Exception()

/**
 * Goes through the frames of ID3 tags in the steps of TagLib 2.1 (id3v2tag.cpp, id3v2frame.cpp, id3v2framefactory.cpp,
 * chapterframe.cpp, tableofcontentsframe.cpp), so that it meets the same chapters inside chapters. Where TagLib is
 * wrong, this has to be wrong in the same way: a frame's "data length", for one, may reach far behind the frame.
 */
internal class Id3Walk(private val file: FileChannel, private val places: Id3Places) {
    private val length = file.size()
    private var stepsLeft = MOST_STEPS
    private var decodableBytesLeft = MOST_DECODED_BYTES
    private var heldBytes = 0L

    private class Tag(val isVersion3: Boolean, val isUnsynchronised: Boolean)

    /** A tag that starts at [start]; nothing happens when there is none. Throws [UnsafeId3]. */
    fun lookInto(start: Long) {
        val header = InFile(start, HEADER_BYTES.toLong()).read(0, HEADER_BYTES)
        if (header.size < HEADER_BYTES || (TAG_SIZE_AT until HEADER_BYTES).any { header[it] < 0 }) return
        val version = header[TAG_VERSION_AT].toInt() and 0xFF
        if (version < 3) return // Has no chapters.
        val content = InFile(start + HEADER_BYTES, sevenBitSizeAt(header, TAG_SIZE_AT))
        if (!places.hasChapterBetween(start, start + HEADER_BYTES + content.size)) return
        val flags = header[TAG_FLAGS_AT].toInt()
        val tag = Tag(isVersion3 = version == 3, isUnsynchronised = flags and 0x80 != 0)
        if (tag.isVersion3 && tag.isUnsynchronised) {
            decoded(content) { lookIntoFrames(it, flags, tag) }
        } else {
            lookIntoFrames(content, flags, tag)
        }
    }

    private fun lookIntoFrames(content: Data, tagFlags: Int, tag: Tag) {
        val hasExtendedHeader = tagFlags and 0x40 != 0
        val hasFooter = tagFlags and 0x10 != 0
        val first = if (hasExtendedHeader) content.synchSafeSizeAt(0).takeIf { it <= content.size } ?: 0 else 0
        val footerBytes = if (hasFooter && content.size >= HEADER_BYTES) HEADER_BYTES else 0
        lookIntoFrames(content, first, content.size - footerBytes, tag, depth = 0)
    }

    private fun lookIntoFrames(data: Data, from: Long, end: Long, tag: Tag, depth: Int) {
        var at = from
        while (at < end - HEADER_BYTES) {
            val frame = frameAt(data, at, tag) ?: return
            if (frame.isChapter) {
                // What is in a compressed one can't be seen here, and no tagger writes one.
                if (depth == DEEPEST || frame.isCompressed) throw UnsafeId3()
                lookIntoChapter(data, at, frame, tag, depth)
            }
            at += HEADER_BYTES + frame.size
        }
    }

    private class Frame(
        val name: String,
        val size: Long,
        val isCompressed: Boolean,
        val isEncrypted: Boolean,
        val isUnsynchronised: Boolean,
        val hasDataLength: Boolean,
    ) {
        val isChapter get() = (name == "CHAP" || name == "CTOC") && !isEncrypted
    }

    /** Null where TagLib stops. */
    private fun frameAt(data: Data, at: Long, tag: Tag): Frame? {
        step()
        val header = data.read(at, HEADER_BYTES)
        if (header.size < HEADER_BYTES) return null
        val name = String(header, 0, NAME_BYTES, Charsets.ISO_8859_1)
        // iTunes puts names of three letters into version 3; none of them is a chapter.
        if (!isName(if (tag.isVersion3) name.removeSuffix("\u0000") else name)) return null
        val flags = header[FRAME_FLAGS_AT].toInt()
        val frame = if (tag.isVersion3) {
            Frame(name, allBitsSizeAt(header, SIZE_AT), flags and 0x80 != 0, flags and 0x40 != 0, false, false)
        } else {
            Frame(name, sizeInVersion4(data, at, header), flags and 0x08 != 0, flags and 0x04 != 0, flags and 0x02 != 0, flags and 0x01 != 0)
        }
        val least = if (frame.hasDataLength) DATA_LENGTH_BYTES else 0
        return frame.takeIf { it.size > least && it.size <= data.size - at }
    }

    /** iTunes writes the sizes of version 3 into version 4: then the next frame's name is where that size says. */
    private fun sizeInVersion4(data: Data, at: Long, header: ByteArray): Long {
        val size = synchSafeSizeAt(header, SIZE_AT)
        if (size <= 127 || isNameBehind(data, at, size)) return size
        val otherSize = allBitsSizeAt(header, SIZE_AT)
        return if (isNameBehind(data, at, otherSize)) otherSize else size
    }

    private fun isNameBehind(data: Data, at: Long, size: Long): Boolean {
        val next = (size + HEADER_BYTES) and 0xFFFFFFFFL
        return isName(String(data.read(at + next, NAME_BYTES), Charsets.ISO_8859_1).padEnd(NAME_BYTES))
    }

    private fun isName(text: String) = text.length >= NAME_BYTES - 1 && text.all { it in 'A'..'Z' || it in '0'..'9' }

    private fun lookIntoChapter(data: Data, at: Long, frame: Frame, tag: Tag, depth: Int) {
        val start = at + HEADER_BYTES
        if (!tag.isVersion3 && (tag.isUnsynchronised || frame.isUnsynchronised)) {
            decoded(data.part(start, frame.size)) { lookIntoFields(it, frame, tag, depth) }
        } else {
            lookIntoFields(data.part(start, data.size - start), frame, tag, depth)
        }
    }

    /** [body]: from the chapter's first byte on, and maybe more than the chapter. */
    private fun lookIntoFields(body: Data, frame: Frame, tag: Tag, depth: Int) {
        val fields = if (frame.hasDataLength) {
            body.part(DATA_LENGTH_BYTES.toLong(), body.synchSafeSizeAt(0))
        } else {
            body.part(0, frame.size)
        }
        val isContents = frame.name == "CTOC"
        if (fields.size < if (isContents) LEAST_CONTENTS_BYTES else LEAST_CHAPTER_BYTES) return
        var first = afterText(fields, 0)
        if (isContents) {
            val entries = fields.read(first + 1, 1).firstOrNull()?.toInt()?.and(0xFF) ?: 0
            first += 2
            repeat(entries) { first = afterText(fields, first) }
        } else {
            first += CHAPTER_TIMES_BYTES
        }
        lookIntoFrames(fields, first, fields.size, tag, depth + 1)
    }

    /** Behind the zero that ends the text at [from]; [from] itself when none does. */
    private fun afterText(data: Data, from: Long): Long {
        step()
        val bytes = data.read(from, LONGEST_TEXT_BYTES)
        val end = bytes.indexOf(0)
        if (end < 0 && bytes.size == LONGEST_TEXT_BYTES) throw UnsafeId3()
        return if (end < 0) from else from + end + 1
    }

    private fun step() {
        if (--stepsLeft < 0) throw UnsafeId3()
    }

    /** Gives [use] the [data] without its "unsynchronisation": a zero that was put behind each 0xFF. */
    private fun decoded(data: Data, use: (Data) -> Unit) {
        decodableBytesLeft -= data.size
        if (heldBytes + data.size > MOST_HELD_BYTES || decodableBytesLeft < 0) throw UnsafeId3()
        heldBytes += data.size
        val bytes = data.read(0, data.size.toInt())
        var count = 0
        var at = 0
        while (at < bytes.size) {
            val byte = bytes[at++]
            bytes[count++] = byte
            if (byte == 0xFF.toByte() && at < bytes.size && bytes[at] == 0.toByte()) at++
        }
        use(InMemory(bytes, 0, count))
        heldBytes -= data.size
    }

    private abstract class Data(val size: Long) {
        /** Fewer bytes at the end. */
        abstract fun read(at: Long, count: Int): ByteArray

        /** What there is of it. */
        abstract fun part(from: Long, size: Long): Data

        fun synchSafeSizeAt(at: Long): Long = read(at, Int.SIZE_BYTES).let { if (it.size < Int.SIZE_BYTES) 0 else synchSafeSizeAt(it, 0) }

        protected fun sizeOfPart(from: Long, wanted: Long) = wanted.coerceAtMost(size - from).coerceAtLeast(0)
    }

    private inner class InFile(private val start: Long, wanted: Long) : Data(wanted.coerceAtMost(length - start).coerceAtLeast(0)) {
        override fun read(at: Long, count: Int): ByteArray = bytesOfFile(start + at, sizeOfPart(at, count.toLong()).toInt())

        override fun part(from: Long, size: Long): Data = InFile(start + from, sizeOfPart(from, size))
    }

    private class InMemory(private val bytes: ByteArray, private val start: Int, size: Int) : Data(size.toLong()) {
        override fun read(at: Long, count: Int): ByteArray {
            val length = sizeOfPart(at, count.toLong()).toInt()
            return if (length == 0) ByteArray(0) else bytes.copyOfRange(start + at.toInt(), start + at.toInt() + length)
        }

        override fun part(from: Long, size: Long): Data {
            val length = sizeOfPart(from, size).toInt()
            return InMemory(bytes, if (length == 0) 0 else start + from.toInt(), length)
        }
    }

    private val window = ByteBuffer.allocate(WINDOW_BYTES).apply { limit(0) }
    private var windowStart = 0L

    private fun bytesOfFile(at: Long, count: Int): ByteArray {
        val bytes = ByteArray(count)
        if (count > WINDOW_BYTES) {
            file.fill(ByteBuffer.wrap(bytes), at)
        } else if (count > 0) {
            if (at < windowStart || at + count > windowStart + window.limit()) {
                window.clear()
                file.fill(window, at)
                window.flip()
                windowStart = at
            }
            val from = (at - windowStart).toInt()
            window.array().copyInto(bytes, 0, from, from + count)
        }
        return bytes
    }

    private companion object {
        /** Real chapters are not inside each other. TagLib ends the app at some 2,000. */
        const val DEEPEST = 8

        /** Frames and texts of a whole file; TagLib itself would take minutes over more. */
        const val MOST_STEPS = 100_000

        /** Only tags with "unsynchronisation" and chapters are held, usually one chapter at a time. */
        const val MOST_HELD_BYTES = 32L * 1024 * 1024
        const val MOST_DECODED_BYTES = 1024L * 1024 * 1024

        const val LONGEST_TEXT_BYTES = 4 * 1024
        const val WINDOW_BYTES = 4 * 1024

        /** Of a tag, of its footer and of a frame. */
        const val HEADER_BYTES = 10
        const val TAG_VERSION_AT = 3
        const val TAG_FLAGS_AT = 5
        const val TAG_SIZE_AT = 6
        const val NAME_BYTES = 4
        const val SIZE_AT = 4
        const val FRAME_FLAGS_AT = 9
        const val DATA_LENGTH_BYTES = 4

        const val LEAST_CHAPTER_BYTES = 18
        const val LEAST_CONTENTS_BYTES = 6
        const val CHAPTER_TIMES_BYTES = 16

        fun allBitsSizeAt(bytes: ByteArray, at: Int): Long = sizeAt(bytes, at, bitsOfEach = 8)

        fun sevenBitSizeAt(bytes: ByteArray, at: Int): Long = sizeAt(bytes, at, bitsOfEach = 7)

        /** Seven bits of each byte, or all when one uses its highest: some programs write it so. */
        fun synchSafeSizeAt(bytes: ByteArray, at: Int): Long =
            if ((0 until Int.SIZE_BYTES).any { bytes[at + it] < 0 }) allBitsSizeAt(bytes, at) else sevenBitSizeAt(bytes, at)

        private fun sizeAt(bytes: ByteArray, at: Int, bitsOfEach: Int): Long =
            (0 until Int.SIZE_BYTES).fold(0L) { size, index -> (size shl bitsOfEach) or (bytes[at + index].toLong() and 0xFF) }
    }
}
