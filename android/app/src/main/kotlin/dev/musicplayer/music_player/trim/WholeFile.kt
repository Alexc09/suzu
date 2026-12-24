package dev.musicplayer.music_player.trim

import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/** The whole file as bytes, read from storage only where it is looked at. */
internal fun FileChannel.mapWhole(): ByteBuffer {
    if (size() > Int.MAX_VALUE) throw TrimCutException("The file is too big")
    return map(FileChannel.MapMode.READ_ONLY, 0, size())
}

internal fun File.mapWhole(): ByteBuffer = RandomAccessFile(this, "r").use { it.channel.mapWhole() }

internal fun ByteBuffer.copyOf(from: Int, to: Int): ByteArray {
    val copy = ByteArray(to - from)
    val view = duplicate()
    view.position(from)
    view.get(copy)
    return copy
}

/** The bytes [from] until [to] without a copy: two views are equal when their bytes are. */
internal fun ByteBuffer.viewOf(from: Int, to: Int): ByteBuffer {
    val view = duplicate()
    view.position(from)
    view.limit(to)
    return view.slice()
}

/** Whether [read] finds a file it can cut. */
internal fun isReadable(read: () -> Unit): Boolean = try {
    read()
    true
} catch (e: TrimCutException) {
    false
} catch (e: IOException) {
    false
}
