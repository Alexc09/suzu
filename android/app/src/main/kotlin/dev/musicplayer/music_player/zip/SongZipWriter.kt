package dev.musicplayer.music_player.zip

import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.zip.Deflater
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

/** One file to put in the zip. [open] is called once, when its turn comes. */
class ZipSource(val nameInZip: String, val open: () -> InputStream)

/** The song file [nameInZip] could not be read; the zip itself was fine so far. */
class SongUnreadableException(val nameInZip: String, cause: Throwable) : IOException(cause.message, cause)

/**
 * Writes a playlist file and songs into one zip, as a stream: nothing is held in memory but a
 * buffer. Songs are stored with deflate level 0, because audio doesn't get smaller, and because
 * a really "stored" entry needs its checksum first, which would mean reading every song twice.
 * java.util.zip writes ZIP64 by itself when the zip needs it (over 4 GB or 65,535 files).
 */
class SongZipWriter(private val bufferBytes: Int = BUFFER_BYTES) {

    /**
     * [onCopied] gets the song bytes copied so far, after every buffer. It may throw to stop.
     * Closes [output] only after everything was written.
     */
    fun write(
        output: OutputStream,
        playlistFileName: String,
        playlistText: String,
        songs: List<ZipSource>,
        onCopied: (Long) -> Unit,
    ) {
        requireSafeNames(listOf(playlistFileName) + songs.map { it.nameInZip })
        val zip = ZipOutputStream(output)
        zip.setLevel(Deflater.NO_COMPRESSION)
        zip.putNextEntry(ZipEntry(playlistFileName))
        zip.write(playlistText.toByteArray(Charsets.UTF_8))
        zip.closeEntry()
        val buffer = ByteArray(bufferBytes)
        var copied = 0L
        for (song in songs) {
            zip.putNextEntry(ZipEntry(song.nameInZip))
            reading(song) { song.open() }.use { input ->
                while (true) {
                    val count = reading(song) { input.read(buffer) }
                    if (count < 0) break
                    zip.write(buffer, 0, count)
                    copied += count
                    onCopied(copied)
                }
            }
            zip.closeEntry()
        }
        zip.close()
    }

    /** Tells a song that can't be read from a zip that can't be written. */
    private inline fun <T> reading(song: ZipSource, read: () -> T): T =
        try {
            read()
        } catch (e: IOException) {
            throw SongUnreadableException(song.nameInZip, e)
        } catch (e: SecurityException) {
            throw SongUnreadableException(song.nameInZip, e)
        }

    private fun requireSafeNames(names: List<String>) {
        for (name in names) {
            require(name.isNotBlank() && name != "." && name != ".." && name.none { it == '/' || it == '\\' || it < ' ' }) {
                "\"$name\" is not a plain file name"
            }
        }
        require(names.distinctBy { it.lowercase() }.size == names.size) { "Two files have the same name" }
    }

    private companion object {
        const val BUFFER_BYTES = 256 * 1024
    }
}
