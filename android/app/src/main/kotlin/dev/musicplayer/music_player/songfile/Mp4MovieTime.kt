package dev.musicplayer.music_player.songfile

import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Makes the movie of a finished M4A count its time in frames. The muxer counts in longer units and rounds the edit
 * list's length down: ffmpeg then leaves out the song's last frames. Rounded up, it would reach over the end, and
 * Media3 would play the silence in front.
 */
internal object Mp4MovieTime {
    private const val HEADER_BYTES = 8
    private const val VERSION_BYTES = 4

    /** What stands in a tkhd between its times and its length: the track's number and 4 bytes for later use. */
    private const val TRACK_NUMBER_BYTES = 8

    /** Behind an elst's version. */
    private const val EDIT_COUNT_BYTES = 4
    private const val MOST_SHORT_LENGTH = 0xFFFFFFFFL

    private class Box(val start: Long, val end: Long)

    /** [file] has one track and at most one edit. */
    fun countInFrames(file: FileChannel, songFrames: Long, sampleRateHz: Int) {
        val movie = needed(file, Box(0, file.size()), "moov")
        val track = needed(file, movie, "trak")
        val movieHeader = needed(file, movie, "mvhd")
        val trackHeader = needed(file, track, "tkhd")
        val edits = child(file, track, "edts")?.let { needed(file, it, "elst") }
        val unitAt = movieHeader.start + VERSION_BYTES + 2 * lengthBytes(file, movieHeader)
        val lengths = listOfNotNull(
            movieHeader to unitAt + Int.SIZE_BYTES,
            trackHeader to trackHeader.start + VERSION_BYTES + 2 * lengthBytes(file, trackHeader) + TRACK_NUMBER_BYTES,
            edits?.let { it to it.start + VERSION_BYTES + EDIT_COUNT_BYTES },
        )
        // Over a day of sound: the muxer's own units still fit, and are right but for a few frames.
        if (songFrames > MOST_SHORT_LENGTH && lengths.any { (box, _) -> lengthBytes(file, box) == Int.SIZE_BYTES }) return
        file.overwrite(numberOf(sampleRateHz.toLong(), Int.SIZE_BYTES), unitAt)
        for ((box, at) in lengths) file.overwrite(numberOf(songFrames, lengthBytes(file, box)), at)
    }

    private fun numberOf(value: Long, bytes: Int): ByteBuffer {
        val number = ByteBuffer.allocate(bytes)
        if (bytes == Long.SIZE_BYTES) number.putLong(value) else number.putInt(value.toInt())
        number.flip()
        return number
    }

    /** Of each time and length in [box]: its version says it. */
    private fun lengthBytes(file: FileChannel, box: Box) =
        if (read(file, box.start, 1).get().toInt() == 1) Long.SIZE_BYTES else Int.SIZE_BYTES

    private fun needed(file: FileChannel, parent: Box, name: String) =
        child(file, parent, name) ?: throw IOException("The M4A has no $name box")

    /** What is in the first box called [name] in [parent]. */
    private fun child(file: FileChannel, parent: Box, name: String): Box? {
        var at = parent.start
        while (at + HEADER_BYTES <= parent.end) {
            val header = read(file, at, HEADER_BYTES)
            val shortSize = header.getInt().toLong() and 0xFFFFFFFFL
            val found = String(header.array(), Int.SIZE_BYTES, Int.SIZE_BYTES, Charsets.ISO_8859_1)
            // A size of 1 says that the real one follows in 8 bytes.
            val isLongSize = shortSize == 1L
            val size = if (isLongSize) read(file, at + HEADER_BYTES, Long.SIZE_BYTES).getLong() else shortSize
            val contentStart = at + HEADER_BYTES + if (isLongSize) Long.SIZE_BYTES else 0
            if (size < contentStart - at || at + size > parent.end) throw IOException("The M4A has a broken $found box")
            if (found == name) return Box(contentStart, at + size)
            at += size
        }
        return null
    }

    private fun read(file: FileChannel, position: Long, count: Int): ByteBuffer {
        val bytes = ByteBuffer.allocate(count)
        while (bytes.hasRemaining()) {
            if (file.read(bytes, position + bytes.position()) < 0) throw IOException("The M4A ends too early")
        }
        bytes.flip()
        return bytes
    }
}
