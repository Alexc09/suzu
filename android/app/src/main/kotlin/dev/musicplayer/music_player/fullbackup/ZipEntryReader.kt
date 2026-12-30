package dev.musicplayer.music_player.fullbackup

import java.io.IOException
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.channels.SeekableByteChannel
import java.util.zip.CRC32
import java.util.zip.DataFormatException
import java.util.zip.Inflater

/**
 * Reads single files of a zip whose list [ZipDirectory] read. Not for several threads: they would share
 * the channel's position. Several streams in one thread are fine.
 */
class ZipEntryReader(private val zip: SeekableByteChannel, private val bufferBytes: Int = BUFFER_BYTES) {

    /**
     * The bytes of [entry], which must have no problem. A file above [maxBytes] is refused at once.
     *
     * The stream gives never more than the stated size. It gives the last bytes only after size and
     * checksum were found right, and throws [UnreadableZipException] otherwise, again at every call. So
     * whoever got `sizeBytes` bytes, or the end, has the whole and right file.
     */
    fun open(entry: ZipDirectoryEntry, maxBytes: Long): InputStream {
        require(entry.problem == null) { "${entry.name} can't be read: ${entry.problem}" }
        if (entry.sizeBytes > maxBytes) {
            throw UnreadableZipException(ZipProblem.TOO_LARGE, "${entry.name} has ${entry.sizeBytes} bytes, more than $maxBytes")
        }
        val packed = PackedBytes(zip, dataOffsetOf(entry), entry.packedBytes)
        val content = if (entry.isDeflated) DeflatedContent(packed, bufferBytes) else StoredContent(packed)
        return CheckedStream(entry, content)
    }

    /** Behind the header in front of the file, which must fit the zip's list. */
    private fun dataOffsetOf(entry: ZipDirectoryEntry): Long {
        val header = zip.bytesAt(entry.headerOffset, LOCAL_HEADER_BYTES)
        if (header.getInt(0) != LOCAL_SIGNATURE) throw damagedZip("${entry.name} is not where the list says")
        val isSameMethod = header.unsignedShort(8) == if (entry.isDeflated) DEFLATED else STORED
        val nameBytes = header.unsignedShort(26)
        val dataOffset = entry.headerOffset + LOCAL_HEADER_BYTES + nameBytes + header.unsignedShort(28)
        if (!isSameMethod || entry.packedBytes > entry.endLimit - dataOffset) {
            throw damagedZip("The header of ${entry.name} doesn't fit the list")
        }
        val name = ByteArray(nameBytes).also { zip.bytesAt(entry.headerOffset + LOCAL_HEADER_BYTES, nameBytes).get(it) }
        if (ZipNameText.of(name).text != entry.name) throw damagedZip("${entry.name} has another name in its header")
        return dataOffset
    }

    companion object {
        /** The header in front of each file, without its name and extra fields. */
        internal const val LOCAL_HEADER_BYTES = 30
        private const val LOCAL_SIGNATURE = 0x04034b50
        private const val STORED = 0
        private const val DEFLATED = 8
        private const val BUFFER_BYTES = 256 * 1024
    }
}

/** The bytes of one file as they lie in the zip. */
private class PackedBytes(private val zip: SeekableByteChannel, private var offset: Long, var leftBytes: Long) {
    /** Fills up to [count] bytes and says how many; 0 only when none are left. */
    fun read(into: ByteArray, at: Int, count: Int): Int {
        val wanted = minOf(count.toLong(), leftBytes).toInt()
        if (wanted == 0) return 0
        zip.position(offset)
        val read = zip.read(ByteBuffer.wrap(into, at, wanted))
        if (read <= 0) throw damagedZip("The zip ends too early")
        offset += read
        leftBytes -= read
        return read
    }
}

/** A file's own bytes, unpacked. */
private interface EntryContent {
    /** Up to [count] bytes, which is above 0; returns 0 only at the end. */
    fun read(into: ByteArray, at: Int, count: Int): Int

    /** Whether every packed byte was used. Asked at the end. */
    fun isUsedUp(): Boolean

    fun close()
}

private class StoredContent(private val packed: PackedBytes) : EntryContent {
    override fun read(into: ByteArray, at: Int, count: Int): Int = packed.read(into, at, count)

    override fun isUsedUp(): Boolean = packed.leftBytes == 0L

    override fun close() = Unit
}

private class DeflatedContent(private val packed: PackedBytes, bufferBytes: Int) : EntryContent {
    private val inflater = Inflater(true)
    private val buffer = ByteArray(bufferBytes)

    override fun read(into: ByteArray, at: Int, count: Int): Int {
        while (!inflater.finished()) {
            // First what it still holds: it can have taken the last packed byte and not given all it made of it.
            val unpacked = try {
                inflater.inflate(into, at, count)
            } catch (e: DataFormatException) {
                throw UnreadableZipException(ZipProblem.DAMAGED, "The packed bytes are broken", e)
            }
            if (unpacked > 0) return unpacked
            // Without this it would ask for ever.
            if (inflater.needsDictionary()) throw damagedZip("The packed bytes need a dictionary")
            if (inflater.needsInput() && !inflater.finished()) {
                val read = packed.read(buffer, 0, buffer.size)
                if (read == 0) throw damagedZip("The packed bytes end too early")
                inflater.setInput(buffer, 0, read)
            }
        }
        return 0
    }

    override fun isUsedUp(): Boolean = inflater.remaining == 0 && packed.leftBytes == 0L

    override fun close() = inflater.end()
}

private class CheckedStream(private val entry: ZipDirectoryEntry, private val content: EntryContent) : InputStream() {
    private val checksum = CRC32()
    private var givenBytes = 0L
    private var isWhole = false
    private var isClosed = false
    private var failure: UnreadableZipException? = null

    override fun read(): Int {
        val one = ByteArray(1)
        return if (read(one, 0, 1) < 0) -1 else one[0].toInt() and 0xFF
    }

    override fun read(into: ByteArray, at: Int, count: Int): Int {
        if (isClosed) throw IOException("The stream is closed")
        failure?.let { throw it }
        if (count == 0) return 0
        return try {
            readChecked(into, at, count)
        } catch (e: UnreadableZipException) {
            failure = e
            throw e
        }
    }

    private fun readChecked(into: ByteArray, at: Int, count: Int): Int {
        if (isWhole) return -1
        val wanted = minOf(count.toLong(), entry.sizeBytes - givenBytes).toInt()
        var read = 0
        if (wanted > 0) {
            read = content.read(into, at, wanted)
            if (read == 0) throw wrongSize("fewer")
            checksum.update(into, at, read)
            givenBytes += read
        }
        if (givenBytes == entry.sizeBytes) checkWhole()
        return if (read > 0) read else -1
    }

    private fun checkWhole() {
        if (content.read(ByteArray(1), 0, 1) > 0) throw wrongSize("more")
        if (!content.isUsedUp()) throw damagedZip("${entry.name} has bytes behind its end")
        if (checksum.value != entry.crc32) {
            throw UnreadableZipException(ZipProblem.WRONG_CHECKSUM, "${entry.name} is damaged")
        }
        isWhole = true
    }

    private fun wrongSize(moreOrFewer: String) =
        UnreadableZipException(ZipProblem.WRONG_SIZE, "${entry.name} has $moreOrFewer than ${entry.sizeBytes} bytes")

    override fun close() {
        if (isClosed) return
        isClosed = true
        content.close()
    }
}
