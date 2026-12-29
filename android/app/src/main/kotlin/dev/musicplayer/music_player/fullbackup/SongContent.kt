package dev.musicplayer.music_player.fullbackup

import android.webkit.MimeTypeMap
import dev.musicplayer.music_player.songwrite.SongFormat
import java.io.InputStream
import java.util.Locale

/** Which files of a backup from a stranger are songs. Anything else is never written to the phone. */
object SongContent {
    const val HEAD_BYTES = 512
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

    /** Lists of songs, which Android calls sounds too. Its own list of songs doesn't take them. */
    private val SONG_LISTS = setOf("audio/mpegurl", "audio/x-mpegurl", "audio/x-scpls")

    /** How programs, archives, documents and pictures start: the place of the text, and the text. */
    private val OTHER_STARTS = listOf(
        0 to "\u007FELF", 0 to "MZ", 0 to "dex\n", 0 to "#!/", 0 to "\u00CA\u00FE\u00BA\u00BE",
        0 to "PK\u0003\u0004", 0 to "PK\u0005\u0006", 0 to "PK\u0007\u0008", 0 to "Rar!\u001A\u0007",
        0 to "7z\u00BC\u00AF\u0027\u001C", 0 to "\u001F\u008B\u0008", 0 to "BZh", 0 to "\u00FD7zXZ", 257 to "ustar",
        0 to "%PDF",
        0 to "\u00FF\u00D8\u00FF", 0 to "\u0089PNG", 0 to "GIF8", 0 to "II*\u0000", 0 to "MM\u0000*",
        4 to "ftypheic", 4 to "ftypheix", 4 to "ftypmif1", 4 to "ftypavif",
    )
    private val WEB_PAGE = Regex("""^(\u00EF\u00BB\u00BF)?\s*<(!doctype|html|head|body|script|svg|\?xml|!--)""", RegexOption.IGNORE_CASE)

    /** Null when neither the app nor Android takes the file's ending for one of a song. */
    fun mimeTypeOf(fileName: String): String? {
        val ending = SongFormat.extensionOf(fileName)
        // Android's own word first: with another type it would add a second ending to the name.
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(ending)
            ?.takeIf { it.startsWith(AUDIO) && it !in SONG_LISTS || it == "application/ogg" } ?: MIME_TYPES[ending]
    }

    /**
     * The name that Android gives a new song called [fileName]: it adds an ending of its own when it takes the
     * file's ending for one of something else. So "Song.mp4", a video to Android, becomes "Song.mp4.m4a".
     */
    fun nameOnPhone(fileName: String): String {
        val type = mimeTypeOf(fileName) ?: return fileName
        val ending = fileName.substringAfterLast('.')
        val types = MimeTypeMap.getSingleton()
        val androids = types.getExtensionFromMimeType(type)
        val stays = androids == null || androids == ending || types.getMimeTypeFromExtension(ending.lowercase(Locale.ROOT)) == type
        return if (stays) fileName else "$fileName.$androids"
    }

    /**
     * Whether the first bytes of a file can be those of a song. The ending alone decides what Android does with the file,
     * so only an empty one is refused, and one that is clearly something else.
     */
    fun startsLikeSong(file: InputStream): Boolean = canBeSong(file.readUpTo(HEAD_BYTES))

    /** The same for [head], the first [HEAD_BYTES] of a file or all of a shorter one. */
    fun canBeSong(head: ByteArray): Boolean {
        val text = String(head, Charsets.ISO_8859_1)
        val isOther = OTHER_STARTS.any { (at, start) -> text.startsWith(start, at) } ||
            text.startsWith("RIFF") && text.startsWith("WEBP", 8) ||
            text.startsWith("BM") && text.startsWith("\u0000\u0000\u0000\u0000", 6) ||
            WEB_PAGE.containsMatchIn(text)
        return head.isNotEmpty() && !isOther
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
