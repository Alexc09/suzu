package dev.musicplayer.music_player.tageditor

import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer

/**
 * Removes every cover (`covr` item) from an MP4/M4A file's iTunes tag
 * (`moov/udta/meta/ilst`). TagLib cannot do this: asked for no pictures it writes an empty
 * `covr` box, and Android's MP4 reader then finds no audio track, so the song no longer plays
 * (seen on the Android 16 emulator, RemoveCoverOnDeviceTest).
 *
 * The `covr` bytes move out of `ilst` into a `free` box placed right after it, inside `meta`:
 * the same layout TagLib uses for its own padding. `meta`, `udta` and `moov` keep their sizes,
 * so nothing after them moves and the chunk offsets of the audio stay right.
 */
object Mp4CoverRemover {
    private const val HEADER_BYTES = 8
    private const val LARGE_HEADER_BYTES = 16

    // `meta` is a full box: 4 bytes of version and flags before its children.
    private const val META_VERSION_AND_FLAGS_BYTES = 4

    private val PATH_TO_ILST = listOf("moov", "udta", "meta", "ilst")

    /** True when the file has no `covr` left (also when it had none); false when it is not a readable MP4. */
    fun removeCovers(file: File): Boolean = RandomAccessFile(file, "rw").use { mp4 ->
        val ilst = findIlst(mp4) ?: return hasMovieBox(mp4)
        val children = boxesIn(mp4, ilst.contentStart, ilst.end) ?: return false
        val covers = children.filter { it.type == "covr" }
        if (covers.isEmpty()) return true
        val removedBytes = covers.sumOf { it.size }
        val kept = children.filter { it.type != "covr" }

        val rewritten = ByteBuffer.allocate(Math.toIntExact(ilst.size))
        val keptContentBytes = kept.sumOf { it.size }
        writeHeader(rewritten, "ilst", ilst.headerBytes + keptContentBytes, ilst.headerBytes)
        for (box in kept) rewritten.put(read(mp4, box.start, box.size))
        writeHeader(rewritten, "free", removedBytes, HEADER_BYTES)
        // The rest of the free box stays zero.
        mp4.seek(ilst.start)
        mp4.write(rewritten.array())
        true
    }

    /** An MP4 with no iTunes tag has no cover to remove. */
    private fun hasMovieBox(mp4: RandomAccessFile): Boolean =
        boxesIn(mp4, 0, mp4.length())?.any { it.type == "moov" } == true

    private fun findIlst(mp4: RandomAccessFile): Box? {
        var start = 0L
        var end = mp4.length()
        var found: Box? = null
        for (type in PATH_TO_ILST) {
            found = boxesIn(mp4, start, end)?.firstOrNull { it.type == type } ?: return null
            start = found.contentStart + if (type == "meta") META_VERSION_AND_FLAGS_BYTES else 0
            end = found.end
        }
        return found
    }

    /** The boxes one after another in [start, end), or null when a size does not fit. */
    private fun boxesIn(mp4: RandomAccessFile, start: Long, end: Long): List<Box>? {
        val boxes = mutableListOf<Box>()
        var position = start
        while (position + HEADER_BYTES <= end) {
            mp4.seek(position)
            val shortSize = mp4.readInt().toUInt().toLong()
            val type = String(read(mp4, position + 4, 4), Charsets.ISO_8859_1)
            val (size, headerBytes) = when (shortSize) {
                0L -> (end - position) to HEADER_BYTES // runs to the end of its parent
                1L -> {
                    mp4.seek(position + HEADER_BYTES)
                    mp4.readLong() to LARGE_HEADER_BYTES
                }
                else -> shortSize to HEADER_BYTES
            }
            if (size < headerBytes || position + size > end) return null
            boxes += Box(type, position, size, headerBytes)
            position += size
        }
        return boxes
    }

    private fun writeHeader(buffer: ByteBuffer, type: String, size: Long, headerBytes: Int) {
        if (headerBytes == LARGE_HEADER_BYTES) {
            buffer.putInt(1).put(type.toByteArray(Charsets.ISO_8859_1)).putLong(size)
        } else {
            buffer.putInt(size.toInt()).put(type.toByteArray(Charsets.ISO_8859_1))
        }
    }

    private fun read(mp4: RandomAccessFile, start: Long, length: Long): ByteArray {
        val bytes = ByteArray(Math.toIntExact(length))
        mp4.seek(start)
        mp4.readFully(bytes)
        return bytes
    }

    private class Box(val type: String, val start: Long, val size: Long, val headerBytes: Int) {
        val contentStart get() = start + headerBytes
        val end get() = start + size
    }
}
