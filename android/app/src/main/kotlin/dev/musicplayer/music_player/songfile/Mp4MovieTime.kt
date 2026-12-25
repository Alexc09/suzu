package dev.musicplayer.music_player.songfile

import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Makes the movie of a finished M4A count its time in frames. The muxer counts in longer units and rounds the edit
 * list's length down: ffmpeg then leaves out the song's last frames. Rounded up, it would reach over the end, and
 * Media3 would play the silence in front.
 */
internal object Mp4MovieTime {
    private const val VERSION_BYTES = 4

    /** What stands in a tkhd between its times and its length: the track's number and 4 bytes for later use. */
    private const val TRACK_NUMBER_BYTES = 8

    /** Behind an elst's version. */
    private const val EDIT_COUNT_BYTES = 4
    private const val MOST_SHORT_LENGTH = 0xFFFFFFFFL

    /** [file] has one track with one edit, which gets the song: [songFrames] from [silenceInFront] on. */
    fun countInFrames(file: FileChannel, silenceInFront: Int, songFrames: Long, sampleRateHz: Int) {
        val movie = Mp4Box.whole(file).needed("moov")
        val track = movie.needed("trak")
        val movieHeader = movie.needed("mvhd")
        val trackHeader = track.needed("tkhd")
        val edits = track.needed("edts").needed("elst")
        val unitAt = movieHeader.start + VERSION_BYTES + 2 * lengthBytes(movieHeader)
        val editAt = edits.start + VERSION_BYTES + EDIT_COUNT_BYTES
        val lengths = listOf(
            movieHeader to unitAt + Int.SIZE_BYTES,
            trackHeader to trackHeader.start + VERSION_BYTES + 2 * lengthBytes(trackHeader) + TRACK_NUMBER_BYTES,
            edits to editAt,
        )
        // Counted in the track's time, which is in frames already.
        file.overwrite(numberOf(silenceInFront.toLong(), lengthBytes(edits)), editAt + lengthBytes(edits))
        // Over a day of sound: the muxer's own units still fit, and are right but for a few frames.
        if (songFrames > MOST_SHORT_LENGTH && lengths.any { (box, _) -> lengthBytes(box) == Int.SIZE_BYTES }) return
        file.overwrite(numberOf(sampleRateHz.toLong(), Int.SIZE_BYTES), unitAt)
        for ((box, at) in lengths) file.overwrite(numberOf(songFrames, lengthBytes(box)), at)
    }

    private fun numberOf(value: Long, bytes: Int): ByteBuffer {
        val number = ByteBuffer.allocate(bytes)
        if (bytes == Long.SIZE_BYTES) number.putLong(value) else number.putInt(value.toInt())
        number.flip()
        return number
    }

    /** Of each time and length in [box]: its version says it. */
    private fun lengthBytes(box: Mp4Box) =
        if (box.bytesAt(0, 1).get().toInt() == 1) Long.SIZE_BYTES else Int.SIZE_BYTES
}
