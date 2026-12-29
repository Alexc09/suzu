package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.songfile.comparableFileName
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.SeekableByteChannel
import java.nio.charset.CharacterCodingException

/** Why one file of a zip is left alone while the others can be read. */
enum class ZipEntryProblem {
    FOLDER,

    LINK,

    /** Not safe to use as a path, or not readable as text. */
    BAD_NAME,
    ENCRYPTED,

    /** Packed in a way other than "stored" and "deflate". */
    OTHER_METHOD,

    /** An earlier file has the same name for Android's storage, so also in other letter cases. */
    REPEATED_NAME,
}

/**
 * One file as the zip's list describes it. [endLimit] is where the next file starts: this one's bytes
 * must end before it. Only a file without a [problem] can be opened.
 */
data class ZipDirectoryEntry(
    val name: String,
    val isDeflated: Boolean,
    val sizeBytes: Long,
    val packedBytes: Long,
    val crc32: Long,
    val headerOffset: Long,
    val endLimit: Long,
    val problem: ZipEntryProblem?,
)

/** Wanted: [maxEntries] 200,000 and [maxListBytes] 64 MB. */
data class ZipDirectoryLimits(val maxEntries: Int, val maxListBytes: Long, val names: ZipNameRules)

/**
 * A zip's list of files, read from its end without touching the files. Android's own ZipFile opens
 * only paths, not the address of a picked file.
 *
 * Made for zips from strangers: where two programs could read a zip differently, it is refused as
 * damaged. That a file's bytes are what the list says is checked by [ZipEntryReader].
 */
class ZipDirectory private constructor(val entries: List<ZipDirectoryEntry>) {
    private val byName = entries.filter { it.problem != ZipEntryProblem.REPEATED_NAME }
        .associateBy { comparableFileName(it.name) }

    /** The file with this name, as Android's storage compares names. Look at its problem first. */
    fun find(name: String): ZipDirectoryEntry? = byName[comparableFileName(name)]

    companion object {
        /**
         * Reads the list of [zip]. A zip that has a name of [onlyOnce] twice is damaged; of other names
         * the first file counts.
         */
        fun read(zip: SeekableByteChannel, limits: ZipDirectoryLimits, onlyOnce: Set<String> = emptySet()): ZipDirectory {
            val end = ZipEnd.find(zip, sizeOf(zip))
            if (end.entryCount > limits.maxEntries || end.listBytes > limits.maxListBytes) {
                throw UnreadableZipException(ZipProblem.TOO_LARGE, "The list of files is too long")
            }
            val listed = ZipListReader(zip, end, limits.names).readAll()
            return ZipDirectory(markRepeated(withEndLimits(listed, end.listOffset), onlyOnce))
        }

        private fun sizeOf(zip: SeekableByteChannel): Long =
            try {
                zip.position(0)
                zip.size()
            } catch (e: IOException) {
                throw UnreadableZipException(ZipProblem.NOT_SEEKABLE, "This file can only be read from front to back", e)
            }

        /**
         * No two files may share bytes: a small zip could otherwise unpack to a huge amount. The header
         * in front of a file can be longer than counted here; [ZipEntryReader] looks at that.
         */
        private fun withEndLimits(listed: List<ListedFile>, listOffset: Long): List<ZipDirectoryEntry> {
            val endLimits = LongArray(listed.size)
            var nextOffset = listOffset
            for (index in listed.indices.sortedByDescending { listed[it].entry.headerOffset }) {
                val offset = listed[index].entry.headerOffset
                val room = nextOffset - offset - ZipEntryReader.LOCAL_HEADER_BYTES - listed[index].nameBytes
                if (room < 0 || listed[index].entry.packedBytes > room) {
                    throw damagedZip("Files share bytes, or lie outside the zip")
                }
                endLimits[index] = nextOffset
                nextOffset = offset
            }
            return listed.mapIndexed { index, file -> file.entry.copy(endLimit = endLimits[index]) }
        }

        private fun markRepeated(entries: List<ZipDirectoryEntry>, onlyOnce: Set<String>): List<ZipDirectoryEntry> {
            val onlyOnceNames = onlyOnce.mapTo(HashSet(), ::comparableFileName)
            val seen = HashSet<String>()
            return entries.map { entry ->
                val name = comparableFileName(entry.name)
                when {
                    seen.add(name) -> entry
                    name in onlyOnceNames -> throw damagedZip("The zip has ${entry.name} twice")
                    else -> entry.copy(problem = entry.problem ?: ZipEntryProblem.REPEATED_NAME)
                }
            }
        }
    }
}

/** The name's length is kept, as the same name stands in front of the file's bytes. */
private class ListedFile(val entry: ZipDirectoryEntry, val nameBytes: Int)

/** Reads the list from front to back, through a buffer that holds at least one whole record. */
private class ZipListReader(private val zip: SeekableByteChannel, private val end: ZipEnd, private val names: ZipNameRules) {
    private var nextOffset = end.listOffset
    private var leftBytes = end.listBytes
    private val buffer = ByteBuffer.allocate(minOf(BUFFER_BYTES.toLong(), end.listBytes).toInt())
        .order(ByteOrder.LITTLE_ENDIAN)
        .apply { limit(0) }

    fun readAll(): List<ListedFile> {
        // Before room is made for so many files.
        if (end.entryCount > end.listBytes / RECORD_BYTES) throw damagedZip("The list of files is too short")
        val files = ArrayList<ListedFile>(end.entryCount.toInt())
        repeat(end.entryCount.toInt()) { files += readFile() }
        if (leftBytes > 0 || buffer.hasRemaining()) throw damagedZip("The list has more files than the zip says")
        return files
    }

    private fun readFile(): ListedFile {
        need(RECORD_BYTES)
        val start = buffer.position()
        if (buffer.getInt(start) != RECORD_SIGNATURE) throw damagedZip("The list of files is broken")
        val nameBytes = buffer.unsignedShort(start + 28)
        val extraBytes = buffer.unsignedShort(start + 30)
        val record = take(RECORD_BYTES + nameBytes + extraBytes + buffer.unsignedShort(start + 32))
        val flags = record.unsignedShort(8)
        val method = record.unsignedShort(10)
        val unixMode = record.unsignedShort(40)
        if (record.unsignedShort(34).let { it != 0 && it != IN_ZIP64_SHORT }) throw damagedZip("The zip has several parts")
        record.position(RECORD_BYTES)
        val name = ByteArray(nameBytes).also { record.get(it) }
        record.limit(record.position() + extraBytes)
        val numbers = Zip64Numbers(record.slice().order(ByteOrder.LITTLE_ENDIAN))
        // In this order in the Zip64 part, and only those that don't fit in the short field.
        val sizeBytes = numbers.real(record.unsignedInt(24))
        val packedBytes = numbers.real(record.unsignedInt(20))
        val headerOffset = numbers.real(record.unsignedInt(42))

        val text = ZipNameText.of(name)
        val problem = when {
            text.text.endsWith(ZipNameRules.SEPARATOR) || unixMode and UNIX_KIND == UNIX_FOLDER -> ZipEntryProblem.FOLDER
            unixMode and UNIX_KIND == UNIX_LINK -> ZipEntryProblem.LINK
            !text.isReadable || !names.isSafePath(text.text) -> ZipEntryProblem.BAD_NAME
            flags and ENCRYPTED_FLAGS != 0 -> ZipEntryProblem.ENCRYPTED
            flags and PATCH_FLAG != 0 || (method != STORED && method != DEFLATED) -> ZipEntryProblem.OTHER_METHOD
            else -> null
        }
        if (problem == null && method == STORED && sizeBytes != packedBytes) throw damagedZip("A stored file has two sizes")
        // Without this, sums of such sizes would overflow.
        if (problem == null && sizeBytes / MOST_PER_PACKED_BYTE > packedBytes) throw damagedZip("A packed file can't be that large")
        val entry = ZipDirectoryEntry(
            name = text.text,
            isDeflated = method == DEFLATED,
            sizeBytes = sizeBytes,
            packedBytes = packedBytes,
            crc32 = record.unsignedInt(16),
            headerOffset = headerOffset,
            endLimit = end.listOffset,
            problem = problem,
        )
        return ListedFile(entry, nameBytes)
    }

    /** Makes sure that the next [count] bytes of the list are in the buffer. */
    private fun need(count: Int) {
        if (buffer.remaining() < count) refill()
        if (buffer.remaining() < count) throw damagedZip("The list of files is cut off")
    }

    /** The next [count] bytes of the list. The next [need] moves them, so use them before. */
    private fun take(count: Int): ByteBuffer {
        need(count)
        val bytes = buffer.slice().order(ByteOrder.LITTLE_ENDIAN)
        bytes.limit(count)
        buffer.position(buffer.position() + count)
        return bytes
    }

    private fun refill() {
        buffer.compact()
        val count = minOf(buffer.remaining().toLong(), leftBytes).toInt()
        buffer.limit(buffer.position() + count)
        zip.fill(nextOffset, buffer)
        buffer.flip()
        nextOffset += count
        leftBytes -= count
    }

    private companion object {
        /** More than the longest record: three fields of 65,535 bytes. */
        const val BUFFER_BYTES = 256 * 1024
        const val RECORD_SIGNATURE = 0x02014b50
        const val RECORD_BYTES = 46
        const val STORED = 0
        const val DEFLATED = 8

        /** Deflate packs at most 258 bytes into 2 bits. */
        const val MOST_PER_PACKED_BYTE = 1032

        /** Encrypted, strongly encrypted, and a list that is encrypted itself. */
        const val ENCRYPTED_FLAGS = 0x0001 or 0x0040 or 0x2000
        const val PATCH_FLAG = 0x0020

        /** The bits of a Unix file mode that say what a file is. */
        const val UNIX_KIND = 0xF000
        const val UNIX_FOLDER = 0x4000
        const val UNIX_LINK = 0xA000
    }
}

/** The numbers of the Zip64 part among a file's [extra] fields. */
private class Zip64Numbers(extra: ByteBuffer) {
    private val numbers: ByteBuffer? = find(extra)

    /** [short] itself, or the next Zip64 number when it says that it is there. */
    fun real(short: Long): Long {
        if (short != IN_ZIP64_INT) return short
        if (numbers == null || numbers.remaining() < Long.SIZE_BYTES) throw damagedZip("A Zip64 number is missing")
        return numbers.getLong().also { if (it < 0) throw damagedZip("A file has a size below 0") }
    }

    /** Bytes after the last whole field are left alone: some programs fill up with zeros. */
    private fun find(extra: ByteBuffer): ByteBuffer? {
        var found: ByteBuffer? = null
        var at = 0
        while (extra.limit() - at >= FIELD_HEADER_BYTES) {
            val fieldStart = at + FIELD_HEADER_BYTES
            val fieldEnd = fieldStart + extra.unsignedShort(at + 2)
            if (fieldEnd > extra.limit()) break
            if (extra.unsignedShort(at) == ZIP64_FIELD) {
                if (found != null) throw damagedZip("A file has two Zip64 parts")
                found = extra.duplicate().order(ByteOrder.LITTLE_ENDIAN).apply { limit(fieldEnd).position(fieldStart) }
            }
            at = fieldEnd
        }
        return found
    }

    private companion object {
        const val FIELD_HEADER_BYTES = 4
        const val ZIP64_FIELD = 0x0001
    }
}

/**
 * A name in a zip. All of today's programs write UTF-8, and macOS does so without setting the flag for
 * it, so the flag is not asked. Bytes that are no UTF-8 still give a text, to have something to show.
 */
internal class ZipNameText private constructor(val text: String, val isReadable: Boolean) {
    companion object {
        fun of(bytes: ByteArray): ZipNameText =
            try {
                ZipNameText(Charsets.UTF_8.newDecoder().decode(ByteBuffer.wrap(bytes)).toString(), isReadable = true)
            } catch (e: CharacterCodingException) {
                ZipNameText(bytes.toString(Charsets.ISO_8859_1), isReadable = false)
            }
    }
}
