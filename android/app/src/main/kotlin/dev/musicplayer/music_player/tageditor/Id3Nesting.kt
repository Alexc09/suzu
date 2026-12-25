package dev.musicplayer.music_player.tageditor

import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Part of [SafeForTagLib]: refuses a file with very many ID3 chapters inside each other (CHAP and CTOC frames, which
 * hold frames of their own: a title, a link, a picture).
 *
 * An ID3 tag can stand at the start of a file, behind other bytes or in a chunk of a WAV, so this looks for the two
 * names in the whole file. The same four bytes by chance in the sound do no harm: only many inside each other count.
 */
object Id3Nesting {
    /** Real chapters are not inside each other. A few seem so, because a size can be read in two ways. */
    private const val DEEPEST = 64

    private const val HEADER_BYTES = 10
    private const val SIZE_AT = 4
    private const val FLAGS_AT = 9

    /** ID3v2.4's and ID3v2.3's "compressed". What is in such a chapter can't be seen here, and no tagger writes one. */
    private const val COMPRESSED = 0x08 or 0x80

    private const val WINDOW_BYTES = 64 * 1024
    private const val C = 'C'.code.toByte()

    fun isSafe(file: FileChannel): Boolean {
        val length = file.size()
        val bytes = ByteArray(WINDOW_BYTES)
        // Where the chapters around the place end.
        val openEnds = mutableListOf<Long>()
        var start = 0L
        while (start + HEADER_BYTES <= length) {
            val count = file.fill(bytes, start)
            val last = count - HEADER_BYTES
            if (last < 0) break
            for (at in 0..last) {
                if (bytes[at] != C || !isChapter(bytes, at)) continue
                val position = start + at
                val size = sizeAt(bytes, at + SIZE_AT, atMost = length - position - HEADER_BYTES) ?: continue
                if (bytes[at + FLAGS_AT].toInt() and COMPRESSED != 0) return false
                openEnds.removeAll { it <= position }
                openEnds.add(position + HEADER_BYTES + size)
                if (openEnds.size > DEEPEST) return false
            }
            start += last + 1
        }
        return true
    }

    private fun isChapter(bytes: ByteArray, at: Int) = hasName(bytes, at, "CHAP") || hasName(bytes, at, "CTOC")

    private fun hasName(bytes: ByteArray, at: Int, name: String) = name.indices.all { bytes[at + it] == name[it].code.toByte() }

    /**
     * The larger of the two ways to read a frame's size: ID3v2.3 uses all bits, ID3v2.4 seven of each byte, and TagLib
     * tries both. Null when it fits in neither way: TagLib then drops the frame.
     */
    private fun sizeAt(bytes: ByteArray, at: Int, atMost: Long): Long? {
        val parts = (0 until Int.SIZE_BYTES).map { bytes[at + it].toLong() and 0xFF }
        val withAllBits = parts.fold(0L) { size, part -> (size shl 8) or part }
        val withSevenBits = parts.fold(0L) { size, part -> (size shl 7) or (part and 0x7F) }
        return listOf(withAllBits, withSevenBits).filter { it in 1..atMost }.maxOrNull()
    }

    /** How many bytes were read from [position]; fewer than fit only at the end of the file. */
    private fun FileChannel.fill(bytes: ByteArray, position: Long): Int {
        val buffer = ByteBuffer.wrap(bytes)
        while (buffer.hasRemaining()) if (read(buffer, position + buffer.position()) < 0) break
        return buffer.position()
    }
}
