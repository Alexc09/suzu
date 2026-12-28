package dev.musicplayer.music_player.fullbackup

import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.channels.SeekableByteChannel

/** [size] bytes of the zip from [position] on, ready to be read. The caller checks the size first. */
internal fun SeekableByteChannel.bytesAt(position: Long, size: Int): ByteBuffer {
    val bytes = ByteBuffer.allocate(size).order(ByteOrder.LITTLE_ENDIAN)
    fill(position, bytes)
    bytes.flip()
    return bytes
}

/** Fills the room left in [bytes]. A zip that ends before that is damaged. */
internal fun SeekableByteChannel.fill(position: Long, bytes: ByteBuffer) {
    position(position)
    while (bytes.hasRemaining()) {
        if (read(bytes) <= 0) throw damagedZip("The zip ends too early")
    }
}

// A zip's numbers have no sign.
internal fun ByteBuffer.unsignedShort(at: Int): Int = getShort(at).toInt() and 0xFFFF
internal fun ByteBuffer.unsignedInt(at: Int): Long = getInt(at).toLong() and 0xFFFFFFFFL

/** What a short field holds when the real number is in the Zip64 part. */
internal const val IN_ZIP64_SHORT = 0xFFFF
internal const val IN_ZIP64_INT = 0xFFFFFFFFL
