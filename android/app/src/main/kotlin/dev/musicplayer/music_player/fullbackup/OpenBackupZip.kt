package dev.musicplayer.music_player.fullbackup

import android.content.ContentResolver
import android.net.Uri
import android.os.ParcelFileDescriptor
import dev.musicplayer.music_player.lyrics.LyricsText
import java.io.Closeable
import java.io.FileNotFoundException
import java.io.IOException
import java.nio.channels.SeekableByteChannel

/** Why a song of a backup is not on the phone after a restore. */
enum class SongProblem {
    /** Its bytes in the zip are not those that were saved, or not there. */
    DAMAGED,

    /** The file is no song, so it is not written. */
    NOT_A_SONG,

    /** Its place or kind is one that this version doesn't restore. */
    NOT_SUPPORTED,

    /** Another file has its place and name. */
    IN_THE_WAY,

    /** Android did not take it. */
    WRITE_FAILED,

    /** It could not be read when the backup was made ([MusicList.leftOut]). */
    NEVER_IN_BACKUP,

    /** The restore ended before it. */
    NOT_REACHED,
}

/** A song of the backup's list. Without a [problem] its file is in the zip as the list says. */
class SongInZip(val song: ListedSong, val entry: ZipDirectoryEntry?, val problem: SongProblem?)

/** The limits for a zip that a stranger may have made. [smallFileBytes]: for each of the app's own files but `music.json`. */
class RestoreLimits(val directory: ZipDirectoryLimits, val musicList: MusicListLimits, val smallFileBytes: Map<String, Long>)

/** A picked zip, open for reading. The same songs in the same order come out each time it is opened. */
class OpenBackupZip(private val zip: SeekableByteChannel, private val limits: RestoreLimits) : Closeable {
    val directory: ZipDirectory = ZipDirectory.read(zip, limits.directory, FullBackupPlan.APP_FILES)
    private val reader = ZipEntryReader(zip)

    /** Small pieces: this one is for the starts of files. */
    private val headReader = ZipEntryReader(zip, HEAD_BUFFER_BYTES)

    /** One of the app's own files, or null when the zip has none with exactly this name. */
    fun appFile(name: String): ZipDirectoryEntry? = directory.find(name)?.takeIf { it.name == name }

    /** Null for a zip without a list of songs. Throws [UnreadableMusicListException]. */
    fun readMusicList(): MusicList? {
        val entry = appFile(MusicList.FILE_NAME) ?: return null
        if (entry.problem != null) throw damagedZip("${entry.name}: ${entry.problem}")
        return reader.open(entry, limits.musicList.maxBytes).use { MusicList.read(it, limits.musicList) }
    }

    /** Every song of [list], compared with the zip's own list of files. Their bytes are not looked at yet. */
    fun songsOf(list: MusicList): List<SongInZip> =
        list.songs.map { song ->
            val entry = directory.find(song.entry)
            val problem = when {
                !isAsListed(entry, song.entry, song.sizeBytes, song.crc32) -> SongProblem.DAMAGED
                SongContent.mimeTypeOf(song.fileName) == null -> SongProblem.NOT_A_SONG
                else -> null
            }
            SongInZip(song, entry, problem)
        } + list.refused.map { SongInZip(it, entry = null, SongProblem.NOT_SUPPORTED) }

    private fun isAsListed(entry: ZipDirectoryEntry?, name: String, sizeBytes: Long, crc32: Long): Boolean =
        entry != null && entry.name == name && entry.problem == null && entry.sizeBytes == sizeBytes && entry.crc32 == crc32

    /** The whole lyrics file of [song], or null when it has none that is good. An error of the storage passes through. */
    fun lyricsOf(song: ListedSong): ByteArray? {
        val listed = song.lyrics ?: return null
        val entry = directory.find(listed.entry)?.takeIf { isAsListed(it, listed.entry, listed.sizeBytes, listed.crc32) } ?: return null
        return try {
            open(entry, LyricsText.MAX_LYRICS_BYTES.toLong()).use { it.readBytes() }.takeIf(BackupLyrics::isLyrics)
        } catch (e: UnreadableZipException) {
            null
        }
    }

    /** Looks at the first bytes. An error of the storage passes through. */
    fun problemOfContent(entry: ZipDirectoryEntry): SongProblem? =
        try {
            val isSong = headReader.open(entry, Long.MAX_VALUE).use(SongContent::startsLikeSong)
            if (isSong) null else SongProblem.NOT_A_SONG
        } catch (e: UnreadableZipException) {
            SongProblem.DAMAGED
        }

    /** The stream says itself when the file is not whole; see [ZipEntryReader.open]. */
    fun open(entry: ZipDirectoryEntry, maxBytes: Long = Long.MAX_VALUE) = reader.open(entry, maxBytes)

    override fun close() = zip.close()

    companion object {
        private const val HEAD_BUFFER_BYTES = 4 * 1024

        /** Opens a picked file for reading only. Every failure is an [IOException]. */
        fun channelOf(resolver: ContentResolver, zip: Uri): SeekableByteChannel =
            try {
                val file = resolver.openFileDescriptor(zip, "r") ?: throw FileNotFoundException("Can't open the backup")
                ParcelFileDescriptor.AutoCloseInputStream(file).channel
            } catch (e: RuntimeException) {
                // The access to the file has ended, or its app has.
                throw IOException("Can't open the backup", e)
            }
    }
}
