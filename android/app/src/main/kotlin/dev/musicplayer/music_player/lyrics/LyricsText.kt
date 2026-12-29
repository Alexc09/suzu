package dev.musicplayer.music_player.lyrics

import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.nio.charset.Charset

/** Turns the bytes of a lyrics file into text, and reads files no bigger than a cap. */
object LyricsText {
    /**
     * Largest lyrics read, from a `.lrc` file or a song's tags. A full song's LRC is a few KB;
     * anything far bigger is not lyrics, and reading it would waste memory and time.
     * `maxLyricsLength` in Dart is the same.
     */
    const val MAX_LYRICS_BYTES = 512 * 1024

    private const val NUL = '\u0000'
    private const val READ_CHUNK_BYTES = 8 * 1024

    private val UTF8_BOM = byteArrayOf(0xEF.toByte(), 0xBB.toByte(), 0xBF.toByte())
    private val UTF16_LE_BOM = byteArrayOf(0xFF.toByte(), 0xFE.toByte())
    private val UTF16_BE_BOM = byteArrayOf(0xFE.toByte(), 0xFF.toByte())

    /**
     * The text of a lyrics file: UTF-16 when it starts with a UTF-16 byte order mark, else UTF-8
     * (a UTF-8 byte order mark is dropped; bad bytes become U+FFFD). Null when there is no text.
     */
    fun decodeFile(bytes: ByteArray): String? {
        val text = when {
            bytes.startsWith(UTF8_BOM) -> String(bytes, UTF8_BOM.size, bytes.size - UTF8_BOM.size, Charsets.UTF_8)
            bytes.startsWith(UTF16_LE_BOM) -> decodeAfterBom(bytes, UTF16_LE_BOM, Charsets.UTF_16LE)
            bytes.startsWith(UTF16_BE_BOM) -> decodeAfterBom(bytes, UTF16_BE_BOM, Charsets.UTF_16BE)
            else -> String(bytes, Charsets.UTF_8)
        }
        return text.takeIf { it.isNotBlank() }
    }

    /** Whether [bytes] can be a lyrics file that the app reads: not too big, and with text, which has no NUL characters. */
    fun isText(bytes: ByteArray): Boolean =
        bytes.size <= MAX_LYRICS_BYTES && decodeFile(bytes)?.contains(NUL) == false

    /** All of [input], or null when it holds more than [maxBytes]. Does not close [input]. */
    fun readCapped(input: InputStream, maxBytes: Int): ByteArray? {
        val collected = ByteArrayOutputStream()
        val chunk = ByteArray(READ_CHUNK_BYTES)
        while (true) {
            val read = input.read(chunk)
            if (read < 0) return collected.toByteArray()
            collected.write(chunk, 0, read)
            if (collected.size() > maxBytes) return null
        }
    }

    private fun decodeAfterBom(bytes: ByteArray, bom: ByteArray, charset: Charset): String =
        String(bytes, bom.size, bytes.size - bom.size, charset)

    private fun ByteArray.startsWith(prefix: ByteArray): Boolean =
        size >= prefix.size && prefix.indices.all { this[it] == prefix[it] }
}
