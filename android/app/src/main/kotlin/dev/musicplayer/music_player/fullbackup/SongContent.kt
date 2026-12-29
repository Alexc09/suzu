package dev.musicplayer.music_player.fullbackup

import android.webkit.MimeTypeMap
import dev.musicplayer.music_player.songwrite.SongFormat
import dev.musicplayer.music_player.trim.Mp3FrameHeader
import java.io.InputStream
import java.nio.ByteBuffer

/** Which files of a backup from a stranger are songs. Anything else is never written to the phone. */
object SongContent {
    private const val HEAD_BYTES = 12

    /** Some MP3 files have other bytes in front of their first frame; players look for it this far. */
    private const val SEARCH_BYTES = 64 * 1024
    private const val AUDIO = "audio/"

    /** Every ending that may come back: the types of [SongFormat], and what else Android lists as songs. */
    private val MIME_TYPES = mapOf(
        "mp3" to "audio/mpeg", "mp2" to "audio/mpeg", "mpga" to "audio/mpeg",
        "m4a" to "audio/mp4", "mp4" to "audio/mp4", "m4b" to "audio/mp4", "m4p" to "audio/mp4", "m4r" to "audio/mp4",
        "3gp" to "audio/3gpp", "3ga" to "audio/3gpp", "3gpp" to "audio/3gpp",
        "flac" to "audio/flac",
        "ogg" to "audio/ogg", "oga" to "audio/ogg", "opus" to "audio/ogg",
        "wav" to "audio/x-wav",
        "aac" to "audio/aac", "amr" to "audio/amr", "awb" to "audio/amr-wb",
        "mka" to "audio/x-matroska", "wma" to "audio/x-ms-wma",
        "aif" to "audio/x-aiff", "aiff" to "audio/x-aiff", "aifc" to "audio/x-aiff",
        "mid" to "audio/midi", "midi" to "audio/midi",
        "ape" to "audio/x-ape", "dsf" to "audio/x-dsf", "wv" to "audio/x-wavpack",
    )

    /** How each type starts: the place of the text, and the text. A song often has the ending of another type. */
    private val STARTS = listOf(
        0 to "ID3", 0 to "fLaC", 0 to "OggS", 4 to "ftyp", 4 to "moov", 4 to "mdat",
        0 to "ADIF", 0 to "#!AMR", 0 to "MThd", 0 to "MAC ", 0 to "DSD ", 0 to "wvPk",
        0 to "\u001A\u0045\u00DF\u00A3", 0 to "\u0030\u0026\u00B2\u0075",
    )

    /** Null when the file's ending is none of a song. Android's list of songs takes only sound types. */
    fun mimeTypeOf(fileName: String): String? {
        val ending = SongFormat.extensionOf(fileName)
        val known = MIME_TYPES[ending] ?: return null
        // Android's own word first: with another type it would add a second ending to the name.
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(ending)
            ?.takeIf { it.startsWith(AUDIO) || it == "application/ogg" } ?: known
    }

    /** Whether the file starts like a song of any type. Reads a few bytes, or up to 64 KB of an unclear file. */
    fun startsLikeSong(file: InputStream): Boolean {
        val head = file.readUpTo(HEAD_BYTES)
        val text = String(head, Charsets.ISO_8859_1)
        val isKnown = STARTS.any { (at, start) -> text.startsWith(start, at) } ||
            text.startsWith("RIFF") && text.startsWith("WAVE", 8) ||
            text.startsWith("FORM") && text.startsWith("AIF", 8) ||
            startsWithSync(head)
        return isKnown || hasMp3Frame(head + file.readUpTo(SEARCH_BYTES - head.size))
    }

    /** A frame of MP3, or of AAC without a container. */
    private fun startsWithSync(head: ByteArray): Boolean =
        head.size >= 2 && head[0] == 0xFF.toByte() && (head[1].toInt() and 0xE0) == 0xE0

    /** Two frames, one behind the other, as single ones turn up in any file. */
    private fun hasMp3Frame(bytes: ByteArray): Boolean {
        val buffer = ByteBuffer.wrap(bytes)
        return bytes.indices.any { at ->
            val frame = Mp3FrameHeader.parse(buffer, at) ?: return@any false
            val next = at + frame.frameBytes
            next == bytes.size || Mp3FrameHeader.parse(buffer, next)?.isSameStreamAs(frame) == true
        }
    }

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
}
