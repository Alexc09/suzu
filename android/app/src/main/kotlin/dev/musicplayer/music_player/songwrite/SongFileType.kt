package dev.musicplayer.music_player.songwrite

import dev.musicplayer.music_player.trim.Mp3Layout
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.nio.ByteBuffer

/**
 * A song's real file type from its first bytes. Some files carry the wrong extension (an M4A
 * named `.mp3`, as some download sites save them); the cutters and TagLib pick the format by name,
 * so they get work copies named by what the file really holds.
 */
object SongFileType {
    /** How many bytes [extensionOf] looks at, after any ID3v2 tags at the start. */
    const val HEAD_BYTES = 12

    /**
     * The extension that fits the file's first bytes: `m4a`, `flac`, `ogg`, `wav` or `mp3`.
     * [named] (the file name's extension, lower case) when the bytes say nothing clear or fit it.
     */
    fun extensionOf(named: String, file: File): String = try {
        file.inputStream().use { extensionOf(named, it) }
    } catch (e: IOException) {
        named
    }

    fun extensionOf(named: String, stream: InputStream): String {
        var head = stream.readUpTo(HEAD_BYTES)
        if (!head.startsWithId3()) return byHead(named, head)
        // ID3v2 tags can stand before MP3 frames and, from some rippers, before a FLAC file's
        // `fLaC` (the cutters skip them alike): the bytes after the tags say which. ADTS AAC and
        // the rest keep the name, as no cutter here reads them behind a tag.
        while (head.startsWithId3()) {
            val tagBytes = Mp3Layout.id3TagBytes(ByteBuffer.wrap(head), 0)
            head = if (tagBytes <= head.size) {
                val rest = head.copyOfRange(tagBytes, head.size)
                rest + stream.readUpTo(HEAD_BYTES - rest.size)
            } else {
                if (!stream.skipFully(tagBytes.toLong() - head.size)) return named
                stream.readUpTo(HEAD_BYTES)
            }
        }
        return when {
            head.hasAscii(0, "fLaC") -> "flac"
            head.isMpegSync() -> "mp3"
            else -> named
        }
    }

    private fun byHead(named: String, head: ByteArray): String {
        val real = when {
            head.hasAscii(4, "ftyp") -> MP4
            head.hasAscii(0, "fLaC") -> "flac"
            head.hasAscii(0, "OggS") -> OGG
            head.hasAscii(0, "RIFF") && head.hasAscii(8, "WAVE") -> "wav"
            head.isMpegSync() -> "mp3"
            else -> return named
        }
        return when {
            real == MP4 && (named in MP4_NAMES || named in OTHER_MP4_NAMES) -> named
            real == OGG && named in OGG_NAMES -> named
            else -> real
        }
    }

    /** Up to [count] bytes; fewer only at the end of the file. (readNBytes needs Android 13.) */
    private fun InputStream.readUpTo(count: Int): ByteArray {
        val bytes = ByteArray(count)
        var filled = 0
        while (filled < count) {
            val read = read(bytes, filled, count - filled)
            if (read < 0) break
            filled += read
        }
        return bytes.copyOf(filled)
    }

    /** Skips [count] bytes; false when the file ends first. */
    private fun InputStream.skipFully(count: Long): Boolean {
        var left = count
        while (left > 0) {
            val skipped = skip(left)
            left -= when {
                skipped > 0 -> skipped
                read() >= 0 -> 1
                else -> return false
            }
        }
        return true
    }

    private fun ByteArray.startsWithId3(): Boolean = size >= Mp3Layout.ID3_HEADER_BYTES && hasAscii(0, "ID3")

    private fun ByteArray.hasAscii(at: Int, text: String): Boolean =
        size >= at + text.length && text.indices.all { this[at + it] == text[it].code.toByte() }

    /** An MPEG audio frame header: 11 set sync bits, then a layer that is not "reserved". */
    private fun ByteArray.isMpegSync(): Boolean =
        size >= 2 && this[0] == 0xFF.toByte() && (this[1].toInt() and 0xE0) == 0xE0 && (this[1].toInt() and 0x06) != 0

    private const val MP4 = "m4a"
    private const val OGG = "ogg"
    private val MP4_NAMES = setOf("m4a", "mp4")

    /**
     * MP4 files whose name says they are more than a song: audiobooks (a cut would drop their
     * chapter list), protected and ringtone files, phone recordings, video. They keep their name,
     * so Trim song and Edit tags refuse them as before; only another type's name (an M4A named
     * `.mp3`) is a wrong name.
     */
    private val OTHER_MP4_NAMES = setOf("m4b", "m4p", "m4r", "m4v", "3gp", "3g2", "3ga", "mov", "qt", "f4a", "f4b", "f4v")
    private val OGG_NAMES = setOf("ogg", "oga", "opus")
}
