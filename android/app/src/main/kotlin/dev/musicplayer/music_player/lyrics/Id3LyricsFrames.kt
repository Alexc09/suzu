package dev.musicplayer.music_player.lyrics

import java.nio.charset.Charset

/** One line of synced lyrics from a tag. */
data class TimedLyric(val startMs: Long, val text: String)

/**
 * Reads the ID3v2 lyrics frames that Media3 hands over undecoded (as `BinaryFrame` data):
 * USLT (unsynced lyrics) and SYLT (synced lyrics), ID3v2.3/2.4 section 4.8 and 4.9. The same
 * layouts are used by the ID3v2.2 frames ULT and SLT.
 */
object Id3LyricsFrames {
    /** Frame ids of unsynced lyrics: ID3v2.3/2.4, then ID3v2.2. */
    val UNSYNCED_FRAME_IDS = setOf("USLT", "ULT")

    /** Frame ids of synced lyrics: ID3v2.3/2.4, then ID3v2.2. */
    val SYNCED_FRAME_IDS = setOf("SYLT", "SLT")

    /**
     * Most entries of synced lyrics read, far above any real song even with one per syllable.
     * `maxSyltEntries` in Dart is the same.
     */
    const val MAX_SYNCED_ENTRIES = 10_000

    private const val LANGUAGE_BYTES = 3
    private const val TIMESTAMP_BYTES = 4

    // ID3 text encodings (the frame's first byte).
    private const val ENCODING_LATIN1 = 0
    private const val ENCODING_UTF16_WITH_BOM = 1
    private const val ENCODING_UTF16_BE = 2
    private const val ENCODING_UTF8 = 3

    // SYLT time stamp formats. MPEG frame counts would need the stream's frame length, so only
    // milliseconds are read.
    private const val TIMESTAMP_FORMAT_MILLISECONDS = 2

    // SYLT content types that hold sung words: 0 "other" (what many taggers write), 1 "lyrics",
    // 2 "text transcription". The rest (chords, trivia, URLs...) are not lyrics.
    private val LYRICS_CONTENT_TYPES = setOf(0, 1, 2)

    /** The text of a USLT frame, or null when the frame is broken or empty. */
    fun parseUnsynced(frame: ByteArray): String? {
        val reader = FrameReader(frame)
        val encoding = reader.readEncoding() ?: return null
        if (!reader.skip(LANGUAGE_BYTES)) return null
        reader.readTerminated(encoding) ?: return null // content descriptor
        return reader.readRest(encoding).trimEnd('\u0000').takeIf { it.isNotBlank() }
    }

    /**
     * The lines of a SYLT frame in file order, or null when the frame is broken, empty, not
     * lyrics, over [MAX_SYNCED_ENTRIES] entries, or timed in MPEG frames. Line text is as stored:
     * taggers often start a line with "\n" to mark a new line (a line without it continues the one
     * before, word by word).
     */
    fun parseSynced(frame: ByteArray): List<TimedLyric>? {
        val reader = FrameReader(frame)
        val encoding = reader.readEncoding() ?: return null
        if (!reader.skip(LANGUAGE_BYTES)) return null
        val timestampFormat = reader.readByte() ?: return null
        val contentType = reader.readByte() ?: return null
        if (timestampFormat != TIMESTAMP_FORMAT_MILLISECONDS) return null
        if (contentType !in LYRICS_CONTENT_TYPES) return null
        reader.readTerminated(encoding) ?: return null // content descriptor
        val lines = mutableListOf<TimedLyric>()
        while (reader.hasMore()) {
            val text = reader.readTerminated(encoding) ?: break
            val startMs = reader.readUInt32() ?: break
            if (lines.size == MAX_SYNCED_ENTRIES) return null
            lines.add(TimedLyric(startMs, text))
        }
        return lines.takeIf { found -> found.any { it.text.isNotBlank() } }
    }

    private enum class TextEncoding(val charset: Charset, val terminatorBytes: Int) {
        LATIN1(Charsets.ISO_8859_1, 1),

        // Java's UTF-16 decoder reads the byte order mark each string starts with.
        UTF16_WITH_BOM(Charsets.UTF_16, 2),
        UTF16_BE(Charsets.UTF_16BE, 2),
        UTF8(Charsets.UTF_8, 1),
    }

    private class FrameReader(private val bytes: ByteArray) {
        private var position = 0

        fun hasMore(): Boolean = position < bytes.size

        fun readByte(): Int? = if (hasMore()) bytes[position++].toInt() and 0xFF else null

        fun readEncoding(): TextEncoding? = when (readByte()) {
            ENCODING_LATIN1 -> TextEncoding.LATIN1
            ENCODING_UTF16_WITH_BOM -> TextEncoding.UTF16_WITH_BOM
            ENCODING_UTF16_BE -> TextEncoding.UTF16_BE
            ENCODING_UTF8 -> TextEncoding.UTF8
            else -> null
        }

        fun skip(count: Int): Boolean {
            if (position + count > bytes.size) return false
            position += count
            return true
        }

        fun readUInt32(): Long? {
            if (position + TIMESTAMP_BYTES > bytes.size) return null
            var value = 0L
            repeat(TIMESTAMP_BYTES) { value = (value shl Byte.SIZE_BITS) or (bytes[position++].toLong() and 0xFF) }
            return value
        }

        /** A string up to its terminator (which is skipped), or null when there is none. */
        fun readTerminated(encoding: TextEncoding): String? {
            val end = terminatorIndex(encoding.terminatorBytes) ?: return null
            val text = String(bytes, position, end - position, encoding.charset)
            position = end + encoding.terminatorBytes
            return text
        }

        fun readRest(encoding: TextEncoding): String {
            val text = String(bytes, position, bytes.size - position, encoding.charset)
            position = bytes.size
            return text
        }

        // Two-byte terminators sit on a character boundary, counted from the string's start.
        private fun terminatorIndex(width: Int): Int? {
            var index = position
            while (index + width <= bytes.size) {
                if ((0 until width).all { bytes[index + it] == ZERO }) return index
                index += width
            }
            return null
        }
    }

    private const val ZERO: Byte = 0
}
