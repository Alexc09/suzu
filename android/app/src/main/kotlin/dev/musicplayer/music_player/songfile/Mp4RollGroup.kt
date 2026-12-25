package dev.musicplayer.music_player.songfile

import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Says in a finished M4A that each packet needs the one before it to sound right, as the MP4 standard asks of AAC (a
 * "roll" sample group). The muxer leaves it out, and Apple's players then ignore the start in the edit list and cut
 * 2,112 frames, which is the silence of their own encoder.
 */
internal object Mp4RollGroup {
    private val ROLL = "roll".toByteArray(Charsets.ISO_8859_1)

    /** The packets before that a player has to decode first. */
    private const val ROLL_DISTANCE: Short = -1

    /** Of a box: its size and its name. */
    private const val HEADER_BYTES = 8

    /** With the length of an entry in it, as the standard wants it for new files. */
    private const val DESCRIPTION_VERSION = 1 shl 24
    private const val VERSION_BYTES = 4L

    /** In an stsz, between the version and the number of packets. */
    private const val SAME_SIZE_BYTES = 4L

    /** [file] has one track and no such group yet. Its index stands behind the sound, so no packet moves. */
    fun add(file: FileChannel) {
        val movie = Mp4Box.whole(file).needed("moov")
        if (movie.end != file.size()) throw BrokenMp4Exception("The M4A's index is not at its end")
        val track = movie.needed("trak")
        val media = track.needed("mdia")
        val mediaInfo = media.needed("minf")
        val table = mediaInfo.needed("stbl")
        val packets = table.needed("stsz").bytesAt(VERSION_BYTES + SAME_SIZE_BYTES, Int.SIZE_BYTES).getInt()

        val groups = listOf(description(), packetsInGroup(packets))
        val added = groups.sumOf { it.remaining() }
        // A few boxes at most: only the index's own end comes behind the packet table.
        val behind = Mp4Box.whole(file).bytesAt(table.end, (file.size() - table.end).toInt())
        file.position(table.end)
        for (bytes in groups + behind) file.append(bytes)
        for (box in listOf(movie, track, media, mediaInfo, table)) file.overwrite(sizeOf(box, added), box.start - HEADER_BYTES)
    }

    /** The one group there is. */
    private fun description() = box("sgpd", ROLL.size + 2 * Int.SIZE_BYTES + Short.SIZE_BYTES, DESCRIPTION_VERSION) {
        put(ROLL).putInt(Short.SIZE_BYTES).putInt(1).putShort(ROLL_DISTANCE)
    }

    /** All [packets] in a row are in group 1. */
    private fun packetsInGroup(packets: Int) = box("sbgp", ROLL.size + 3 * Int.SIZE_BYTES, version = 0) {
        put(ROLL).putInt(1).putInt(packets).putInt(1)
    }

    private fun box(name: String, contentBytes: Int, version: Int, content: ByteBuffer.() -> Unit): ByteBuffer {
        val size = HEADER_BYTES + Int.SIZE_BYTES + contentBytes
        val bytes = ByteBuffer.allocate(size).putInt(size).put(name.toByteArray(Charsets.ISO_8859_1)).putInt(version)
        bytes.content()
        bytes.flip()
        return bytes
    }

    /** The muxer writes the index's sizes in 4 bytes: [M4aFile.fits] keeps it far below 4 GB. */
    private fun sizeOf(box: Mp4Box, added: Int): ByteBuffer {
        val size = ByteBuffer.allocate(Int.SIZE_BYTES).putInt((HEADER_BYTES + box.size + added).toInt())
        size.flip()
        return size
    }
}
