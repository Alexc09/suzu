package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.trim.TestOgg
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.Base64

/** Puts tags into an Opus file the way TagLib does it (read in its source, oggfile.cpp and oggpage.cpp). */
object TaggedOpus {
    /** TagLib divides a packet that needs more than one page into pieces of this size. */
    private const val SPLIT_BYTES = 32 * 255
    private const val FRONT_COVER = 3

    /** The "OpusTags" packet with [texts] ("NAME=value"). */
    fun tagsPacket(vararg texts: String): ByteArray {
        val all = texts.map { it.toByteArray() }
        val packet = ByteBuffer.allocate(16 + all.sumOf { 4 + it.size }).order(ByteOrder.LITTLE_ENDIAN)
        packet.put("OpusTags".toByteArray()).putInt(0).putInt(all.size)
        for (text in all) packet.putInt(text.size).put(text)
        return packet.array()
    }

    /** A FLAC picture block in Base64. */
    fun coverText(picture: ByteArray, mimeType: String): String {
        val block = ByteBuffer.allocate(32 + mimeType.length + picture.size).putInt(FRONT_COVER)
            .putInt(mimeType.length).put(mimeType.toByteArray()).putInt(0)
            // Width, height, depth and number of colours: 0 stands for "not said".
            .putInt(0).putInt(0).putInt(0).putInt(0).putInt(picture.size).put(picture)
        return "METADATA_BLOCK_PICTURE=" + Base64.getEncoder().encodeToString(block.array())
    }

    /** [opus] with [tags] on as many pages as they need; all later pages get new numbers and checksums, nothing else. */
    fun withTags(opus: ByteArray, tags: ByteArray): ByteArray {
        val pages = TestOgg.pagesOf(opus)
        val first = pages.first()
        val soundStart = 1 + pages.drop(1).indexOfFirst { page -> page.segments.any { it < 255 } } + 1
        val pieces = tags.toList().chunked(SPLIT_BYTES) { it.toByteArray() }
        val tagPages = pieces.mapIndexed { i, piece ->
            val isEnd = i == pieces.lastIndex
            val segments = List(piece.size / 255) { 255 } + if (isEnd) listOf(piece.size % 255) else emptyList()
            TestOgg.page(if (i == 0) 0 else 1, 0, 1 + i, segments, piece, first.serial)
        }
        val sound = pages.drop(soundStart).mapIndexed { i, page ->
            TestOgg.page(page.flags, page.granule, 1 + tagPages.size + i, page.segments, page.body, page.serial)
        }
        return TestOgg.join(listOf(TestOgg.page(first.flags, first.granule, 0, first.segments, first.body, first.serial)) + tagPages + sound)
    }
}
