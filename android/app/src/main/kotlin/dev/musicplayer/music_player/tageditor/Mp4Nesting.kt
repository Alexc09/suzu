package dev.musicplayer.music_player.tageditor

import android.os.ParcelFileDescriptor
import java.io.FileInputStream
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Whether TagLib can open a file without ending the app. It goes into an MP4's boxes by calling itself, with no limit
 * until TagLib 2.3, so a small file of thousands of boxes inside each other fills its stack.
 *
 * This walks the boxes the way TagLib does (mp4atom.cpp): only the end of the file limits a box, not the box around it.
 * A file of another type ends the walk at its first bytes.
 */
object Mp4Nesting {
    /** Real files have about 8. */
    private const val DEEPEST = 32

    /** A recording of many hours in parts has some 100,000. */
    private const val MOST_BOXES = 1_000_000

    private const val HEADER_BYTES = 8
    private const val LONG_HEADER_BYTES = 16
    private const val WINDOW_BYTES = 8 * 1024

    private val CONTAINERS = setOf("moov", "udta", "mdia", "meta", "ilst", "stbl", "minf", "moof", "traf", "trak", "stsd")

    /** The first boxes of a `meta` without version and flags. */
    private val FIRST_IN_PLAIN_META = setOf("hdlr", "ilst", "mhdr", "ctry", "lang")

    /** Leaves the place that [song] is read from as it is. False also when it can't be read. */
    fun isSafe(song: ParcelFileDescriptor): Boolean = try {
        // Not closed: that would close [song].
        isSafe(FileInputStream(song.fileDescriptor).channel)
    } catch (e: IOException) {
        false
    }

    fun isSafe(file: FileChannel): Boolean = Walk(file).isSafe()

    private class Walk(private val file: FileChannel) {
        private val length = file.size()
        private val window = ByteBuffer.allocate(WINDOW_BYTES).apply { limit(0) }
        private var windowStart = 0L

        /** Where the open boxes end, the innermost last. */
        private val openEnds = ArrayDeque<Long>()

        fun isSafe(): Boolean {
            var position = 0L
            var boxes = 0
            while (position + HEADER_BYTES <= length) {
                while (openEnds.isNotEmpty() && position >= openEnds.last()) openEnds.removeLast()
                if (++boxes > MOST_BOXES) return false
                val header = headerAt(position) ?: return true // TagLib stops here too.
                if (header.type in CONTAINERS) {
                    openEnds.addLast(position + header.size)
                    if (openEnds.size > DEEPEST) return false
                    position = firstChildOf(header, position)
                } else {
                    position += header.size
                }
            }
            return true
        }

        private fun headerAt(position: Long): Header? {
            val shortSize = bytesAt(position, HEADER_BYTES)?.int?.toUInt()?.toLong() ?: return null
            val size = when (shortSize) {
                0L -> length - position
                1L -> bytesAt(position + HEADER_BYTES, Long.SIZE_BYTES)?.long ?: return null
                else -> shortSize
            }
            if (size < HEADER_BYTES || size > length - position) return null
            return Header(typeAt(position), size, if (shortSize == 1L) LONG_HEADER_BYTES else HEADER_BYTES)
        }

        private fun firstChildOf(header: Header, position: Long): Long {
            val content = position + header.bytes
            return content + when (header.type) {
                "meta" -> if (typeAt(content) in FIRST_IN_PLAIN_META) 0 else VERSION_AND_FLAGS_BYTES
                "stsd" -> VERSION_AND_FLAGS_BYTES + ENTRY_COUNT_BYTES
                else -> 0
            }
        }

        private fun typeAt(position: Long): String {
            val bytes = bytesAt(position + Int.SIZE_BYTES, Int.SIZE_BYTES) ?: return ""
            return String(ByteArray(Int.SIZE_BYTES).also(bytes::get), Charsets.ISO_8859_1)
        }

        /** Null when the file ends before. */
        private fun bytesAt(position: Long, count: Int): ByteBuffer? {
            if (position + count > length) return null
            if (position < windowStart || position + count > windowStart + window.limit()) {
                window.clear()
                windowStart = position
                while (window.hasRemaining()) if (file.read(window, windowStart + window.position()) < 0) break
                window.flip()
                if (window.limit() < count) return null
            }
            return window.duplicate().apply { position((position - windowStart).toInt()) }
        }
    }

    private class Header(val type: String, val size: Long, val bytes: Int)

    private const val VERSION_AND_FLAGS_BYTES = 4
    private const val ENTRY_COUNT_BYTES = 4
}
