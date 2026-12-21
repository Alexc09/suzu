package dev.musicplayer.music_player.songwrite

import java.io.File
import java.io.IOException
import java.io.InputStream

/**
 * A song's real file type from its first bytes. Some files carry the wrong extension (an M4A
 * named `.mp3`, as some download sites save them); the cutters and TagLib pick the format by name,
 * so they get work copies named by what the file really holds.
 */
object SongFileType {
    /** How many first bytes [extensionOf] looks at. */
    const val HEAD_BYTES = 12

    /**
     * The extension that fits [head] (the file's first bytes): `m4a`, `flac`, `ogg`, `wav` or `mp3`.
     * [named] (the file name's extension, lower case) when the bytes say nothing clear or fit it.
     */
    fun extensionOf(named: String, head: ByteArray): String {
        val real = when {
            head.hasAscii(4, "ftyp") -> MP4
            head.hasAscii(0, "fLaC") -> "flac"
            head.hasAscii(0, "OggS") -> OGG
            head.hasAscii(0, "RIFF") && head.hasAscii(8, "WAVE") -> "wav"
            head.hasAscii(0, "ID3") || head.isMpegSync() -> "mp3"
            else -> return named
        }
        return when {
            real == MP4 && named in MP4_NAMES -> named
            real == OGG && named in OGG_NAMES -> named
            else -> real
        }
    }

    fun extensionOf(named: String, file: File): String = try {
        file.inputStream().use { extensionOf(named, it) }
    } catch (e: IOException) {
        named
    }

    fun extensionOf(named: String, stream: InputStream): String = extensionOf(named, stream.readNBytes(HEAD_BYTES))

    private fun ByteArray.hasAscii(at: Int, text: String): Boolean =
        size >= at + text.length && text.indices.all { this[at + it] == text[it].code.toByte() }

    /** An MPEG audio frame header: 11 set sync bits, then a layer that is not "reserved". */
    private fun ByteArray.isMpegSync(): Boolean =
        size >= 2 && this[0] == 0xFF.toByte() && (this[1].toInt() and 0xE0) == 0xE0 && (this[1].toInt() and 0x06) != 0

    private const val MP4 = "m4a"
    private const val OGG = "ogg"
    private val MP4_NAMES = setOf("m4a", "mp4")
    private val OGG_NAMES = setOf("ogg", "oga", "opus")
}
