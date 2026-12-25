package dev.musicplayer.music_player.tageditor

import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Part of [SafeForTagLib]: refuses a file with many ID3 chapters inside each other (CHAP and CTOC frames, which hold
 * frames of their own: a title, a link, a picture).
 *
 * TagLib looks for an ID3 tag at the start of a file, behind other bytes, or in a chunk of a WAV, AIFF or DSD file. This
 * takes every place that could be one, and looks into it as TagLib does ([Id3Walk]). Most files hold no chapter at all.
 */
object Id3Nesting {
    fun isSafe(file: FileChannel): Boolean {
        val places = Id3Places.of(file)
        // First: the search ended there, so what follows is not known.
        if (places.areTooMany) return false
        if (places.chapters.isEmpty()) return true
        val walk = Id3Walk(file, places)
        return try {
            places.tags.distinct().forEach(walk::lookInto)
            true
        } catch (e: UnsafeId3) {
            false
        }
    }
}

/** Where a file may hold an ID3 tag, and where the name of a chapter frame stands: a frame, a text, or by chance. */
internal class Id3Places private constructor(val tags: List<Long>, val chapters: List<Long>) {
    val areTooMany = tags.size >= MOST || chapters.size >= MOST

    /** [chapters] are in the order of the file. */
    fun hasChapterBetween(start: Long, end: Long): Boolean {
        val next = chapters.binarySearch(start).let { if (it < 0) -it - 1 else it }
        return next < chapters.size && chapters[next] < end
    }

    companion object {
        /** A recorded radio stream of ten hours has some 4,000 tags, an audiobook some hundred chapters. */
        private const val MOST = 100_000

        private const val WINDOW_BYTES = 64 * 1024
        private const val NAME_BYTES = 4

        /** After a chunk's name comes its size: 4 bytes in a WAV or AIFF, 8 in a DSDIFF. */
        private const val CHUNK_HEADER_BYTES = 8
        private const val LONG_CHUNK_HEADER_BYTES = 12

        /** A DSF file says at this place where its tag is. */
        private const val DSF_TAG_PLACE_AT = 20L

        fun of(file: FileChannel): Id3Places {
            val tags = mutableListOf<Long>()
            val chapters = mutableListOf<Long>()
            dsfTagOf(file)?.let(tags::add)
            val bytes = ByteArray(WINDOW_BYTES)
            var start = 0L
            while (tags.size < MOST && chapters.size < MOST) {
                val last = file.fill(ByteBuffer.wrap(bytes), start) - NAME_BYTES
                for (at in 0..last) {
                    when (bytes[at]) {
                        'C'.code.toByte() -> if (bytes.has("CHAP", at) || bytes.has("CTOC", at)) chapters.add(start + at)
                        'I'.code.toByte(), 'i'.code.toByte() -> {
                            if (bytes.has("ID3", at)) tags.add(start + at)
                            if (bytes.has("ID3 ", at) || bytes.has("id3 ", at)) {
                                tags.add(start + at + CHUNK_HEADER_BYTES)
                                tags.add(start + at + LONG_CHUNK_HEADER_BYTES)
                            }
                        }
                    }
                }
                if (last < WINDOW_BYTES - NAME_BYTES) break
                start += last + 1
            }
            return Id3Places(tags, chapters)
        }

        private fun dsfTagOf(file: FileChannel): Long? {
            val start = ByteBuffer.allocate(DSF_TAG_PLACE_AT.toInt() + Long.SIZE_BYTES)
            if (file.fill(start, 0) < start.capacity() || !start.array().has("DSD ", 0)) return null
            return java.lang.Long.reverseBytes(start.getLong(DSF_TAG_PLACE_AT.toInt())).takeIf { it > 0 }
        }

        private fun ByteArray.has(name: String, at: Int) = name.indices.all { this[at + it] == name[it].code.toByte() }
    }
}

/** How many bytes were read from [position]; fewer than fit only at the end of the file. */
internal fun FileChannel.fill(buffer: ByteBuffer, position: Long): Int {
    while (buffer.hasRemaining()) if (read(buffer, position + buffer.position()) < 0) break
    return buffer.position()
}
