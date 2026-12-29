package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.songfile.SongStamp
import java.io.Closeable
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.util.concurrent.CancellationException
import java.util.zip.Deflater
import java.util.zip.ZipEntry
import java.util.zip.ZipFile
import java.util.zip.ZipOutputStream

/**
 * A song of the library that belongs in the backup. [isMissing]: the last scan did not find it. Its file was deleted, or
 * its card was out and may be back.
 */
data class BackupSong(val mediaStoreId: Long, val path: String, val title: String, val isMissing: Boolean = false)

/** A song's file, open for reading only. */
interface OpenBackupSong : Closeable {
    val input: InputStream

    /** Size and time of the file as they are now. */
    fun stamp(): SongStamp
}

/** One file as it was written into the zip. */
data class WrittenFile(val name: String, val sizeBytes: Long, val crc32: Long)

/** What [FullBackupWriter] wrote. [files]: everything in the zip, in order, also songs that were cut off and are not in [list]. */
class WrittenBackup(val files: List<WrittenFile>, val list: MusicList)

/** Not one song could be read, so this would be no backup of the music. */
class NoSongReadableException(val leftOut: List<LeftOutSong>) : IOException("No song could be read")

/**
 * Writes a full backup as one stream: the files of the small backup, the songs, then [MusicList]. Of a song only a
 * buffer is in memory. Songs have deflate level 0, for the reasons told at SongZipWriter.
 *
 * A song that can't be read, changes meanwhile, or would be refused by a restore, is left out and named; it never ends the backup. [open] opens a
 * song, after waiting for a write of the app itself.
 *
 * Behind a song that is whole goes its lyrics file, which [lyricsOf] gives ([BackupLyrics]). Without one, and with more than
 * [maxLyricsFiles] of them or a list of songs over [maxMusicListBytes], the song is saved all the same.
 */
class FullBackupWriter(
    private val names: ZipNameRules,
    private val open: (BackupSong) -> OpenBackupSong,
    private val bufferBytes: Int = BUFFER_BYTES,
    private val lyricsOf: (BackupSong) -> ByteArray? = { null },
    private val maxLyricsFiles: Int = Int.MAX_VALUE,
    private val maxMusicListBytes: Long = Long.MAX_VALUE,
) {
    /**
     * [onProgress] gets the songs that are done and the song bytes copied, before each song and after every buffer. It
     * may throw [CancellationException] to stop. Closes [output] only after everything was written.
     */
    fun write(output: OutputStream, smallZip: File, songs: List<BackupSong>, onProgress: (songsDone: Int, copiedBytes: Long) -> Unit): WrittenBackup {
        val zip = CountedZip(output)
        copySmallFiles(smallZip, zip)
        zip.stream.setLevel(Deflater.NO_COMPRESSION)
        val listed = ArrayList<ListedSong>()
        val leftOut = ArrayList<LeftOutSong>()
        val lyricsEntries = LyricsEntries(names, maxLyricsFiles)
        val buffer = ByteArray(bufferBytes)
        var copiedBytes = 0L
        FullBackupPlan(names).plan(songs.map { it.path }).forEachIndexed { index, planned ->
            onProgress(index, copiedBytes)
            val file = copySong(songs[index], planned.entry, zip, buffer) { count ->
                copiedBytes += count
                onProgress(index, copiedBytes)
            }
            if (file == null) {
                leftOut += LeftOutSong(planned.path, songs[index].title, MusicList.UNREADABLE)
            } else {
                val lyrics = lyricsOf(songs[index])?.let { bytes ->
                    lyricsEntries.add(planned, bytes) { entry -> zip.add(entry) { it.write(bytes) } }
                }
                listed += ListedSong(planned.entry, planned.path, planned.relativePath, planned.fileName, file.sizeBytes, file.crc32, lyrics)
            }
        }
        if (listed.isEmpty()) throw NoSongReadableException(leftOut)
        onProgress(songs.size, copiedBytes)
        val list = MusicList(listed, leftOut).withLyricsUpTo(maxMusicListBytes)
        zip.stream.setLevel(Deflater.DEFAULT_COMPRESSION)
        zip.add(MusicList.FILE_NAME) { list.write(it) }
        zip.stream.close()
        return WrittenBackup(zip.files, list)
    }

    private fun copySmallFiles(smallZip: File, zip: CountedZip) = ZipFile(smallZip).use { small ->
        for (entry in small.entries()) {
            check(entry.name in SMALL_FILES) { "${entry.name} does not belong in a backup" }
            val written = zip.add(entry.name) { output -> small.getInputStream(entry).use { it.copyTo(output, bufferBytes) } }
            // ZipFile does not compare the checksum by itself.
            if (written.sizeBytes != entry.size || written.crc32 != entry.crc) throw IOException("${entry.name} is damaged")
        }
    }

    /**
     * Null when the song is not whole in the zip. A zip that is written as a stream can't take anything back, so one
     * that breaks off leaves a cut file there.
     */
    private fun copySong(song: BackupSong, entry: String, zip: CountedZip, buffer: ByteArray, onCopied: (Int) -> Unit): WrittenFile? {
        // What no restore would take back must not count as saved.
        if (SongContent.mimeTypeOf(song.path.substringAfterLast(ZipNameRules.SEPARATOR)) == null) return null
        val source = readingOrNull { open(song) } ?: return null
        try {
            val before = readingOrNull { source.stamp() } ?: return null
            // Before the file gets its name in the zip: most songs that can't be read fail here.
            var count = readingOrNull { source.input.readFull(buffer) } ?: return null
            if (!SongContent.canBeSong(buffer.copyOf(minOf(count, SongContent.HEAD_BYTES).coerceAtLeast(0)))) return null
            var isRead = true
            var copied = 0L
            val file = zip.add(entry) { output ->
                // A song that grows without end stops here too.
                while (count >= 0 && copied <= before.bytes) {
                    output.write(buffer, 0, count)
                    copied += count
                    onCopied(count)
                    count = readingOrNull { source.input.read(buffer) } ?: END.also { isRead = false }
                }
            }
            // The time too: a song written over meanwhile, with as many bytes, would be half old and half new.
            return file.takeIf { isRead && copied == before.bytes && readingOrNull { source.stamp() } == before }
        } finally {
            readingOrNull { source.close() }
        }
    }

    /** Fills [buffer] as far as the song goes, as one read can bring only a few bytes. */
    private fun InputStream.readFull(buffer: ByteArray): Int {
        var filled = 0
        while (filled < minOf(buffer.size, SongContent.HEAD_BYTES)) {
            val count = read(buffer, filled, buffer.size - filled)
            if (count < 0) break
            filled += count
        }
        return filled
    }

    /** Null for a failure of the song; a failure of the zip passes through elsewhere. */
    private inline fun <T : Any> readingOrNull(read: () -> T): T? =
        try {
            read()
        } catch (e: IOException) {
            null
        } catch (e: CancellationException) {
            throw e
        } catch (e: RuntimeException) {
            // No permission, or a storage that was taken out.
            null
        }

    private class CountedZip(output: OutputStream) {
        val stream = ZipOutputStream(output)
        val files = ArrayList<WrittenFile>()

        fun add(name: String, write: (OutputStream) -> Unit): WrittenFile {
            val entry = ZipEntry(name)
            stream.putNextEntry(entry)
            write(stream)
            stream.closeEntry()
            // ZipOutputStream has filled these in.
            return WrittenFile(name, entry.size, entry.crc).also(files::add)
        }
    }

    private companion object {
        const val BUFFER_BYTES = 256 * 1024

        /** What a stream answers at its end. */
        const val END = -1
        val SMALL_FILES = FullBackupPlan.APP_FILES - MusicList.FILE_NAME
    }
}
