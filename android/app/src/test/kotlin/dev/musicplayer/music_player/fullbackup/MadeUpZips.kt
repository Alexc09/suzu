package dev.musicplayer.music_player.fullbackup

import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.SeekableByteChannel
import java.util.zip.CRC32
import java.util.zip.Deflater
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

internal val NAME_RULES = ZipNameRules(maxPartBytes = 255, maxParts = 32)
internal val DIRECTORY_LIMITS = ZipDirectoryLimits(maxEntries = 200_000, maxListBytes = 64L * 1024 * 1024, names = NAME_RULES)
internal const val MAX_LIST_BYTES = 100_000L

/** The bytes of the made-up files; the zips in test/resources/fullbackup were made with the same rule. */
internal fun madeUpBytes(seed: Int, size: Int) = ByteArray(size) { (it * 31 + it / 251 + seed).toByte() }

internal fun crcOf(bytes: ByteArray): Long = CRC32().apply { update(bytes) }.value

/** A zip in memory. */
internal class BytesChannel(private val bytes: ByteArray) : SeekableByteChannel {
    private var position = 0L
    override fun read(into: ByteBuffer): Int {
        if (position >= bytes.size) return -1
        val count = minOf(into.remaining().toLong(), bytes.size - position).toInt()
        into.put(bytes, position.toInt(), count)
        position += count
        return count
    }
    override fun position() = position
    override fun position(newPosition: Long) = apply { position = newPosition }
    override fun size() = bytes.size.toLong()
    override fun write(from: ByteBuffer) = throw UnsupportedOperationException()
    override fun truncate(size: Long) = throw UnsupportedOperationException()
    override fun isOpen() = true
    override fun close() = Unit
}

internal fun directoryOf(zip: ByteArray, limits: ZipDirectoryLimits = DIRECTORY_LIMITS, onlyOnce: Set<String> = FullBackupPlan.APP_FILES) =
    ZipDirectory.read(BytesChannel(zip), limits, onlyOnce)

internal fun readEntry(zip: ByteArray, entry: ZipDirectoryEntry): ByteArray =
    ZipEntryReader(BytesChannel(zip)).open(entry, Long.MAX_VALUE).use { it.readBytes() }

internal fun javaZip(files: Map<String, ByteArray>, level: Int = Deflater.DEFAULT_COMPRESSION, isStored: Boolean = false): ByteArray {
    val output = ByteArrayOutputStream()
    ZipOutputStream(output).use { zip ->
        zip.setLevel(level)
        for ((name, content) in files) {
            val entry = ZipEntry(name)
            if (isStored) {
                entry.method = ZipEntry.STORED
                entry.size = content.size.toLong()
                entry.crc = crcOf(content)
            }
            zip.putNextEntry(entry)
            zip.write(content)
            zip.closeEntry()
        }
    }
    return output.toByteArray()
}

/** One file of a hand-made zip. Everything that a hostile zip can lie about can be set. */
internal class HandMadeFile(
    val name: String,
    val packed: ByteArray = madeUpBytes(1, 10),
    val method: Int = 0,
    val size: Long = packed.size.toLong(),
    val packedSize: Long = packed.size.toLong(),
    val crc: Long = crcOf(packed),
    val flags: Int = 0,
    val unixMode: Int = 0,
    val localName: String = name,
    val headerOffset: Long? = null,
    val isZip64: Boolean = false,
)

internal fun littleEndian(size: Int, fill: ByteBuffer.() -> Unit): ByteArray =
    ByteBuffer.allocate(size).order(ByteOrder.LITTLE_ENDIAN).apply(fill).array()

internal fun localHeader(file: HandMadeFile): ByteArray {
    val name = file.localName.toByteArray()
    return littleEndian(30 + name.size) {
        putInt(0x04034b50).putShort(20).putShort(file.flags.toShort()).putShort(file.method.toShort()).putInt(0)
        putInt(file.crc.toInt()).putInt(file.packedSize.toInt()).putInt(file.size.toInt())
        putShort(name.size.toShort()).putShort(0).put(name)
    }
}

internal fun listRecord(file: HandMadeFile, headerOffset: Long): ByteArray {
    val name = file.name.toByteArray()
    val extraBytes = if (file.isZip64) 28 else 0
    fun short(number: Long) = if (file.isZip64) -1 else number.toInt()
    return littleEndian(46 + name.size + extraBytes) {
        putInt(0x02014b50).putShort(20).putShort(20).putShort(file.flags.toShort()).putShort(file.method.toShort()).putInt(0)
        putInt(file.crc.toInt()).putInt(short(file.packedSize)).putInt(short(file.size))
        putShort(name.size.toShort()).putShort(extraBytes.toShort()).putShort(0).putShort(0).putShort(0)
        putInt(file.unixMode shl 16).putInt(short(headerOffset)).put(name)
        if (file.isZip64) putShort(1).putShort(24).putLong(file.size).putLong(file.packedSize).putLong(headerOffset)
    }
}

internal fun zipEnd(entryCount: Int, listBytes: Long, listOffset: Long): ByteArray = littleEndian(22) {
    putInt(0x06054b50).putInt(0).putShort(entryCount.toShort()).putShort(entryCount.toShort())
    putInt(listBytes.toInt()).putInt(listOffset.toInt()).putShort(0)
}

internal fun zip64End(entryCount: Long, listBytes: Long, listOffset: Long): ByteArray = littleEndian(76) {
    putInt(0x06064b50).putLong(44).putShort(45).putShort(45).putInt(0).putInt(0)
    putLong(entryCount).putLong(entryCount).putLong(listBytes).putLong(listOffset)
    putInt(0x07064b50).putInt(0).putLong(listOffset + listBytes).putInt(1)
}

internal fun handMadeZip(vararg files: HandMadeFile, entryCount: Int = files.size): ByteArray {
    val output = ByteArrayOutputStream()
    val offsets = files.map { file ->
        output.size().toLong().also {
            output.write(localHeader(file))
            output.write(file.packed)
        }
    }
    val listOffset = output.size().toLong()
    files.forEachIndexed { index, file -> output.write(listRecord(file, file.headerOffset ?: offsets[index])) }
    output.write(zipEnd(entryCount, output.size() - listOffset, listOffset))
    return output.toByteArray()
}
