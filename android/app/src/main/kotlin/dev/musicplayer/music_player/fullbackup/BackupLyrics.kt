package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.lyrics.LrcFileSource
import dev.musicplayer.music_player.lyrics.LyricsText
import dev.musicplayer.music_player.lyrics.SongFileLocation
import dev.musicplayer.music_player.songfile.comparableFileName
import java.io.IOException
import java.util.concurrent.CancellationException
import java.util.zip.CRC32

/** Reads the lyrics file (`.lrc`) beside a song for a full backup: the first of [sources] that finds one. */
class BackupLyrics(private val sources: List<LrcFileSource>) {
    /** Null without a file that a restore would put back, and for every failure: the song counts, not its lyrics. Blocking. */
    fun read(song: BackupSong): ByteArray? =
        try {
            SongFileLocation.fromPath(song.path)
                ?.let { location -> sources.firstNotNullOfOrNull { it.readLrcFile(location, song.path) } }
                ?.takeIf(::isLyrics)
        } catch (e: CancellationException) {
            throw e
        } catch (e: IOException) {
            null
        } catch (e: RuntimeException) {
            // No permission, or a storage that was taken out.
            null
        }

    companion object {
        /** Whether a file may go into a backup and come back from one: text, and no program, archive or web page. */
        fun isLyrics(bytes: ByteArray): Boolean =
            LyricsText.isText(bytes) && SongContent.canBeSong(bytes.copyOf(minOf(bytes.size, SongContent.HEAD_BYTES)))
    }
}

/** The lyrics files of one zip, at most [maxFiles]. Of each only the name, size and checksum stay in memory. */
internal class LyricsEntries(private val names: ZipNameRules, private val maxFiles: Int) {
    private val taken = HashMap<String, ListedLyrics>()

    /**
     * Puts [bytes] beside [song] in the zip with [write], which gets the name. The same lyrics for two songs ("one.mp3" and
     * "one.flac") are there once. Other lyrics with a taken name go below the next `music (2)/`, `music (3)/` and so on.
     * Null when there is no safe name or no place left.
     */
    fun add(song: PlannedSong, bytes: ByteArray, write: (entry: String) -> WrittenFile): ListedLyrics? {
        val crc32 = CRC32().apply { update(bytes) }.value
        val fileName = song.fileName.substringBeforeLast('.') + SongFileLocation.LRC_ENDING
        val roots = sequenceOf(song.entry.substringBefore(ZipNameRules.SEPARATOR)) +
            generateSequence(2) { it + 1 }.map(FullBackupPlan::musicRoot)
        for (root in roots) {
            val entry = root + ZipNameRules.SEPARATOR + song.relativePath + fileName
            if (!names.isSafePath(entry)) return null
            val there = taken[comparableFileName(entry)]
            if (there == null) {
                if (taken.size >= maxFiles) return null
                val file = write(entry)
                return ListedLyrics(entry, file.sizeBytes, file.crc32).also { taken[comparableFileName(entry)] = it }
            }
            if (there.sizeBytes == bytes.size.toLong() && there.crc32 == crc32) return there
        }
        return null
    }
}
