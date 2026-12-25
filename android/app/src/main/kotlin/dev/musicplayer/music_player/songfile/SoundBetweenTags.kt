package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.trim.FlacBlock
import dev.musicplayer.music_player.trim.FlacMetadata
import dev.musicplayer.music_player.trim.Mp3Layout
import dev.musicplayer.music_player.trim.OggPageFields
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer

/**
 * The part of an MP3 or FLAC that writing tags must not change: from behind the tags and pictures at the start to the
 * ID3v1 tag at the end, or the file's end. The rest may grow and shrink, also in a file that had tags before.
 *
 * In an M4A it is what the sound's box holds, together with [index], which says where in the file each packet is. Both
 * must stay as they are, and the sound at its place. An Ogg file has its own check: [OggSound].
 */
internal class SoundBetweenTags private constructor(
    private val file: RandomAccessFile,
    private val start: Long,
    private val end: Long,
    private val index: Mp4Box? = null,
) {
    private fun isSameAs(other: SoundBetweenTags): Boolean =
        end - start == other.end - other.start && lastBytes().contentEquals(other.lastBytes()) && hasSameIndex(other)

    private fun hasSameIndex(other: SoundBetweenTags): Boolean {
        if (index == null || other.index == null) return index == other.index
        return start == other.start && hasSameBytes(index, other.index)
    }

    /** In pieces: the index of a long song is megabytes large. */
    private fun hasSameBytes(one: Mp4Box, other: Mp4Box): Boolean =
        one.size == other.size && (0L until one.size step COMPARED_BYTES).all { offset ->
            val count = minOf(COMPARED_BYTES, one.size - offset).toInt()
            one.bytesAt(offset, count) == other.bytesAt(offset, count)
        }

    private fun lastBytes(): ByteArray =
        ByteArray(minOf(COMPARED_BYTES, end - start).toInt()).also {
            file.seek(end - it.size)
            file.readFully(it)
        }

    companion object {
        private const val COMPARED_BYTES = 64L * 1024
        private const val ID3_MARK = "ID3"
        private const val ID3V1_MARK = "TAG"
        private const val ID3V1_BYTES = 128
        private const val MPEG_SYNC = 0xFFE0

        /** The name of an MP4's first box, behind its size. */
        private const val MP4_MARK = "ftyp"

        /**
         * Whether [tagged] has as much sound as [song], with the same end. A header can still give the right length when
         * the end is missing or was never written. True for a kind of [song] that is not known here.
         */
        fun isSame(song: File, tagged: File): Boolean = RandomAccessFile(song, "r").use { songFile ->
            RandomAccessFile(tagged, "r").use { taggedFile ->
                if (songFile.hasAscii(0, OggPageFields.MARK)) return OggSound.isSame(songFile, taggedFile)
                val expected = find(songFile) ?: return true
                find(taggedFile)?.isSameAs(expected) == true
            }
        }

        /** Null when this is no whole M4A, no MP3 and no FLAC. */
        private fun find(file: RandomAccessFile): SoundBetweenTags? =
            if (file.hasAscii(Int.SIZE_BYTES.toLong(), MP4_MARK)) findInMp4(file) else findBehindTags(file)

        private fun findInMp4(file: RandomAccessFile): SoundBetweenTags? = try {
            val boxes = Mp4Box.whole(file.channel)
            val sound = boxes.needed("mdat")
            SoundBetweenTags(file, sound.start, sound.end, index = boxes.needed("moov").needed("trak"))
        } catch (e: BrokenMp4Exception) {
            null
        }

        private fun findBehindTags(file: RandomAccessFile): SoundBetweenTags? {
            val afterId3 = id3End(file)
            val start = when {
                file.hasAscii(afterId3, FlacMetadata.MARK) -> flacBlocksEnd(file, afterId3 + FlacMetadata.MARK.length)
                file.bytesAt(afterId3, Short.SIZE_BYTES)?.let { it.getShort().toInt() and MPEG_SYNC == MPEG_SYNC } == true -> afterId3
                else -> null
            } ?: return null
            val id3v1 = file.length() - ID3V1_BYTES
            val end = if (id3v1 >= start && file.hasAscii(id3v1, ID3V1_MARK)) id3v1 else file.length()
            return if (start <= end) SoundBetweenTags(file, start, end) else null
        }

        private fun id3End(file: RandomAccessFile): Long {
            var position = 0L
            // Some files carry more than one ID3v2 tag in a row.
            while (file.hasAscii(position, ID3_MARK)) {
                val header = file.bytesAt(position, Mp3Layout.ID3_HEADER_BYTES) ?: break
                position += Mp3Layout.id3TagBytes(header, 0)
            }
            return position
        }

        private fun flacBlocksEnd(file: RandomAccessFile, firstBlock: Long): Long? {
            var position = firstBlock
            do {
                // The last block's flag, 7 bits of type, 24 bits of size.
                val header = file.bytesAt(position, FlacBlock.HEADER_BYTES)?.getInt() ?: return null
                position += FlacBlock.HEADER_BYTES + (header and 0xFFFFFF)
                val isLast = header < 0
            } while (!isLast)
            return position
        }

        private fun RandomAccessFile.hasAscii(position: Long, text: String): Boolean =
            bytesAt(position, text.length)?.array()?.contentEquals(text.toByteArray(Charsets.US_ASCII)) == true

        /** Null when the file ends before that. */
        private fun RandomAccessFile.bytesAt(position: Long, count: Int): ByteBuffer? {
            if (position + count > length()) return null
            seek(position)
            return ByteBuffer.wrap(ByteArray(count).also(::readFully))
        }
    }
}
