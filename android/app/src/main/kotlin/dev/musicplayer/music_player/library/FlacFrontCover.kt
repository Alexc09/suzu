package dev.musicplayer.music_player.library

import dev.musicplayer.music_player.trim.FlacBlock
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * The front cover of a FLAC file that holds several pictures. Android's own reader does not look for it: with
 * a front and then a back cover in the file it gave the back cover (seen on Android 16).
 */
object FlacFrontCover {
    private const val MARK = 0x664C6143 // "fLaC"
    private const val PICTURE = 6
    private const val FRONT_COVER = 3
    private const val INT_BYTES = 4L

    /** Width, height, depth and colours, between a picture's texts and its size. */
    private const val LOOK_BYTES = 16L

    /** Null when Android's own choice is right: no FLAC file, fewer than two pictures, or no front cover. */
    fun find(file: FileChannel): ByteArray? = try {
        val pictures = pictureBlocks(file)
        if (pictures.size < 2) {
            null
        } else {
            pictures.firstOrNull { file.intAt(it.offset.toLong()) == FRONT_COVER }?.let { file.imageOf(it) }
        }
    } catch (_: IOException) {
        null // Cut off, or no file one can jump in.
    }

    private fun pictureBlocks(file: FileChannel): List<FlacBlock> {
        if (file.intAt(0) != MARK) return emptyList()
        val pictures = ArrayList<FlacBlock>()
        var position = INT_BYTES
        do {
            val header = file.intAt(position)
            val block = FlacBlock(
                (header ushr 24) and 0x7F,
                Math.toIntExact(position + FlacBlock.HEADER_BYTES),
                header and 0xFFFFFF,
            )
            if (block.type == PICTURE) pictures += block
            position = block.offset.toLong() + block.size
        } while (header >= 0 && position < MAX_METADATA_BYTES)
        return pictures
    }

    /** The picture type, then the kind of image and a description, each after its length, then the image. */
    private fun FileChannel.imageOf(block: FlacBlock): ByteArray? {
        val end = block.offset.toLong() + block.size
        var position = block.offset + INT_BYTES
        repeat(2) { position += INT_BYTES + unsignedAt(position) }
        position += LOOK_BYTES
        if (position + INT_BYTES > end) return null
        val size = unsignedAt(position)
        position += INT_BYTES
        if (size == 0L || size > end - position) return null
        return bytesAt(position, size.toInt()).array()
    }

    private fun FileChannel.intAt(position: Long): Int = bytesAt(position, INT_BYTES.toInt()).getInt(0)

    private fun FileChannel.unsignedAt(position: Long): Long = intAt(position).toLong() and 0xFFFFFFFFL

    private fun FileChannel.bytesAt(position: Long, count: Int): ByteBuffer {
        val bytes = ByteBuffer.allocate(count)
        while (bytes.hasRemaining()) {
            if (read(bytes, position + bytes.position()) < 0) throw IOException("The file ends in its metadata")
        }
        return bytes
    }

    /** More than any real file has in front of its sound; ends the search in a broken one. */
    private const val MAX_METADATA_BYTES = 256L * 1024 * 1024
}
