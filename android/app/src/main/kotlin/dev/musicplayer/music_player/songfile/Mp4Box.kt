package dev.musicplayer.music_player.songfile

import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/** The boxes in the file do not fit together, or one is missing. The disk's own errors stay plain [IOException]s. */
internal class BrokenMp4Exception(message: String) : IOException(message)

/** What is in one box of an MP4 file, from [start] to [end], without its size and name. */
internal class Mp4Box private constructor(private val file: FileChannel, val start: Long, val end: Long) {
    val size = end - start

    fun needed(name: String): Mp4Box = child(name) ?: throw BrokenMp4Exception("The M4A has no $name box")

    /** The first box called [name] in this one. */
    fun child(name: String): Mp4Box? {
        var at = start
        while (at + HEADER_BYTES <= end) {
            val header = read(file, at, HEADER_BYTES)
            val shortSize = header.getInt().toLong() and 0xFFFFFFFFL
            val found = String(header.array(), Int.SIZE_BYTES, Int.SIZE_BYTES, Charsets.ISO_8859_1)
            // A size of 1 says that the real one follows in 8 bytes.
            val isLongSize = shortSize == 1L
            val size = if (isLongSize) read(file, at + HEADER_BYTES, Long.SIZE_BYTES).getLong() else shortSize
            val contentStart = at + HEADER_BYTES + if (isLongSize) Long.SIZE_BYTES else 0
            if (size < contentStart - at || size > end - at) throw BrokenMp4Exception("The M4A has a broken $found box")
            if (found == name) return Mp4Box(file, contentStart, at + size)
            at += size
        }
        return null
    }

    /** [count] bytes from [offset] in this box. */
    fun bytesAt(offset: Long, count: Int): ByteBuffer = read(file, start + offset, count)

    companion object {
        private const val HEADER_BYTES = 8

        /** The box around all others: the file itself. */
        fun whole(file: FileChannel) = Mp4Box(file, 0, file.size())

        private fun read(file: FileChannel, position: Long, count: Int): ByteBuffer {
            val bytes = ByteBuffer.allocate(count)
            while (bytes.hasRemaining()) {
                if (file.read(bytes, position + bytes.position()) < 0) throw BrokenMp4Exception("The M4A ends too early")
            }
            bytes.flip()
            return bytes
        }
    }
}
