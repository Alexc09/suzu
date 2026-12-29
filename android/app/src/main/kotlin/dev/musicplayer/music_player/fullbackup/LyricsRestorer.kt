package dev.musicplayer.music_player.fullbackup

import android.os.Build
import android.os.ParcelFileDescriptor
import android.system.ErrnoException
import androidx.annotation.RequiresApi
import dev.musicplayer.music_player.lyrics.SongFileLocation
import dev.musicplayer.music_player.songfile.SongFileFailedException
import dev.musicplayer.music_player.songfile.SongFileProblem
import dev.musicplayer.music_player.songfile.SongFileRoom
import dev.musicplayer.music_player.system.ExportFolderPaths
import java.io.FileDescriptor
import java.io.IOException

/** Puts lyrics files (`.lrc`) back beside their songs. It only ever makes new files. For Android 11 and newer; blocking. */
@RequiresApi(Build.VERSION_CODES.Q)
class LyricsRestorer(
    private val notes: SongRestoreNotes,
    private val target: RestoredSongTarget,
    private val room: SongFileRoom,
    private val syncToDisk: (FileDescriptor) -> Unit,
    /** Whether something is at a path, as far as Android tells the app. */
    private val hasFile: (path: String) -> Boolean,
) {
    /**
     * Adds what [lyrics] gives beside the song at [songPath]. True when a lyrics file is there now, also one from before,
     * which is not even opened. False when Android takes none in that folder, or [lyrics] gives null.
     *
     * Throws [SongFileFailedException] without room for it, what [lyrics] throws, and what the storage throws.
     */
    fun add(songPath: String, lyrics: () -> ByteArray?): Boolean {
        val song = SongFileLocation.fromPath(songPath) ?: return false
        if (song.storageRoot != ExportFolderPaths.PRIMARY_STORAGE_ROOT) return false
        val topFolder = song.folderPath.substringBefore(ZipNameRules.SEPARATOR)
        // In Android's own spelling, as Android 11 compares letter cases.
        val (allowed, mimeType) = MIME_TYPES.entries.firstOrNull { it.key.equals(topFolder, ignoreCase = true) } ?: return false
        val fileName = song.lrcFileName
        if (fileName.toByteArray().size > MAX_NAME_BYTES) return false
        if (hasFile(songPath.substringBeforeLast(ZipNameRules.SEPARATOR) + ZipNameRules.SEPARATOR + fileName)) return true
        val bytes = lyrics() ?: return false
        if (room.checkOnPhone(bytes.size.toLong()).problem != null) {
            throw SongFileFailedException(SongFileProblem.NO_SPACE, "No room for a lyrics file")
        }
        return write(bytes, allowed + song.folderPath.substring(topFolder.length) + ZipNameRules.SEPARATOR, fileName, mimeType)
    }

    private fun write(bytes: ByteArray, relativePath: String, fileName: String, mimeType: String): Boolean {
        val temporaryName = notes.begin(fileName)
        var isNamed = false
        try {
            val file = target.createLyrics(relativePath, mimeType, temporaryName)
            val descriptor = target.open(file)
            ParcelFileDescriptor.AutoCloseOutputStream(descriptor).use { output ->
                output.write(bytes)
                try {
                    syncToDisk(output.fd)
                } catch (e: ErrnoException) {
                    throw IOException("The lyrics did not get to the disk", e)
                }
                if (descriptor.statSize != bytes.size.toLong()) throw IOException("The new file has ${descriptor.statSize} bytes")
            }
            val hasItsName = target.publishLyrics(file, fileName)
            isNamed = true
            return hasItsName
        } finally {
            notes.end(temporaryName, isNamed, target)
        }
    }

    private companion object {
        /**
         * The top folders where Android takes lyrics files, and as what. Android 11 takes its own type for them, a kind of
         * subtitles, only in Music and Movies. A file of no known type goes into Download and Documents on every version.
         * In Podcasts, Audiobooks and the like Android takes only sound files.
         */
        val MIME_TYPES = mapOf(
            "Music" to "application/lrc",
            "Movies" to "application/lrc",
            "Download" to "application/octet-stream",
            "Documents" to "application/octet-stream",
        )
        const val MAX_NAME_BYTES = 255
    }
}
