package dev.musicplayer.music_player.fullbackup

import android.content.ContentResolver
import android.content.Context
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import dev.musicplayer.music_player.lyrics.DirectLrcFileSource
import dev.musicplayer.music_player.lyrics.LrcFolders
import dev.musicplayer.music_player.lyrics.LyricsFolderGrants
import dev.musicplayer.music_player.lyrics.PickedFolderLrcFileSource
import dev.musicplayer.music_player.songfile.HalfFile
import dev.musicplayer.music_player.songfile.PickedFolderSongFileTarget
import dev.musicplayer.music_player.songfile.SongFileFailedException
import dev.musicplayer.music_player.songfile.SongFileProblem
import dev.musicplayer.music_player.songfile.SongFileRoom
import dev.musicplayer.music_player.songfile.SongFileRoomCheck
import dev.musicplayer.music_player.songfile.SongFileTarget
import dev.musicplayer.music_player.songfile.comparableFileName
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileDescriptor
import java.io.FileInputStream
import java.io.FileNotFoundException
import java.io.FileOutputStream
import java.io.FilterOutputStream
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.CancellationException

/**
 * What to save. [treeUri] is the picked folder. [smallZip] is the app's own copy of the small backup
 * ([FullBackupNotes.newSmallZip]), which is deleted when the save ends. [songBytes] is the size of
 * the [songs] that the library does not miss.
 */
class FullBackupRequest(
    val treeUri: Uri,
    val smallZip: File,
    val songs: List<BackupSong>,
    val songBytes: Long,
    /** What a restore takes of [MusicList]. */
    val maxMusicListBytes: Long,
)

/** How far a save is. [songCount] and [songBytes] are all that is copied, as far as the sizes are known. */
data class FullBackupStep(val songsDone: Int, val songCount: Int, val copiedBytes: Long, val songBytes: Long)

/**
 * Saves one full backup in a picked folder, so that a whole and checked zip or nothing is there afterwards, and no
 * other file is ever written over or deleted. Until it is whole, the zip has a hidden temporary name, which a note on
 * the disk holds for [FullBackupCleanup]. Blocking.
 */
class FullBackupSave(
    private val resolver: ContentResolver,
    private val notes: FullBackupNotes,
    private val limits: ZipDirectoryLimits,
    private val room: SongFileRoom,
    private val openSong: (BackupSong, isStopped: () -> Boolean) -> OpenBackupSong,
    /** [BackupSongFiles.isDeleted]. */
    private val isDeleted: (BackupSong) -> Boolean,
    /** [BackupLyrics.read]. */
    private val lyricsOf: (BackupSong) -> ByteArray? = { null },
    private val targetOf: (Uri) -> SongFileTarget = { PickedFolderSongFileTarget(resolver, it) },
    private val syncToDisk: (FileDescriptor) -> Unit = Os::fsync,
    private val nowMs: () -> Long = System::currentTimeMillis,
) {
    constructor(context: Context, limits: ZipDirectoryLimits) : this(context, limits, BackupSongFiles(context))

    private constructor(context: Context, limits: ZipDirectoryLimits, songs: BackupSongFiles) : this(
        context.contentResolver,
        FullBackupNotes(context),
        limits,
        SongFileRoom(FullBackupNotes(context).smallZipFolder),
        songs::open,
        songs::isDeleted,
        BackupLyrics(
            listOf(
                DirectLrcFileSource(LrcFolders(isKept = true)),
                PickedFolderLrcFileSource(context.contentResolver, LyricsFolderGrants(context), LrcFolders(isKept = true)),
            ),
        )::read,
    )

    /**
     * [isStopped] is asked before each song, after each buffer and before the zip gets its name; after that the backup
     * counts as saved. [onProgress] is called very often.
     */
    fun save(asked: FullBackupRequest, isStopped: () -> Boolean, onProgress: (FullBackupStep) -> Unit): FullBackupEnd {
        var request = asked
        var expectedBytes = expectedBytesOf(request)
        val target = targetOf(request.treeUri)
        return try {
            // First: a half zip of an earlier time can take the room that is needed now.
            FullBackupCleanup(notes, targetOf).cleanUp()
            if (!target.isAvailable()) return FullBackupEnd.FolderGone
            request = lookForMissing(asked, isStopped)
            expectedBytes = expectedBytesOf(request)
            val check = room.checkWrittenOnce(expectedBytes, request.treeUri)
            when (check.problem) {
                null -> write(request, target, isStopped, onProgress)
                SongFileProblem.TOO_LARGE -> FullBackupEnd.CardLimit(expectedBytes)
                else -> noRoom(check)
            }
        } catch (e: CancellationException) {
            FullBackupEnd.Stopped
        } catch (e: NoSongReadableException) {
            // Before IOException, which it is.
            FullBackupEnd.NoSongReadable(e.leftOut)
        } catch (e: SongFileFailedException) {
            if (e.problem == SongFileProblem.FOLDER_UNAVAILABLE) FullBackupEnd.FolderGone else FullBackupEnd.Failed(e.toString())
        } catch (e: IOException) {
            endOf(e, request, target, expectedBytes)
        } catch (e: RuntimeException) {
            // What folder apps throw when the storage or the access is gone.
            endOf(IOException(e), request, target, expectedBytes)
        } finally {
            request.smallZip.delete()
        }
    }

    /**
     * [asked] with only the missing songs that are back, and with their sizes, or that may still be on a card. Those are
     * left out and named later. A deleted one is no part of the library any more.
     */
    private fun lookForMissing(asked: FullBackupRequest, isStopped: () -> Boolean): FullBackupRequest {
        var songBytes = asked.songBytes
        val songs = asked.songs.filter { song ->
            if (!song.isMissing) return@filter true
            if (isStopped()) throw CancellationException("The full backup was stopped")
            try {
                songBytes += openSong(song, isStopped).use { it.stamp().bytes }
                true
            } catch (e: CancellationException) {
                throw e
            } catch (e: FileNotFoundException) {
                !isDeleted(song)
            } catch (e: IOException) {
                true
            } catch (e: RuntimeException) {
                // No permission, or a storage that is out.
                true
            }
        }
        return FullBackupRequest(asked.treeUri, asked.smallZip, songs, songBytes, asked.maxMusicListBytes)
    }

    private fun write(
        request: FullBackupRequest,
        target: SongFileTarget,
        isStopped: () -> Boolean,
        onProgress: (FullBackupStep) -> Unit,
    ): FullBackupEnd {
        fun stopIfAsked() {
            if (isStopped()) throw CancellationException("The full backup was stopped")
        }
        stopIfAsked()
        val baseName = baseNameNow()
        val note = notes.begin(baseName + ENDING, request.treeUri)
        var file: Uri? = null
        var isSaved = false
        try {
            file = target.create(note.temporaryName)
            val written = writeZip(file, request, { openSong(it, isStopped) }) { songsDone, copiedBytes ->
                stopIfAsked()
                onProgress(FullBackupStep(songsDone, request.songs.size, copiedBytes, request.songBytes))
            }
            val bytes = check(file, written, request.maxMusicListBytes)
            stopIfAsked()
            val fileName = publish(target, file, note, baseName)
            isSaved = true
            return FullBackupEnd.Saved(fileName, written.list.songs.size, bytes, written.list.leftOut)
        } finally {
            if (isSaved) notes.forget(note) else removeHalfFile(target, file, note)
        }
    }

    private fun writeZip(
        file: Uri,
        request: FullBackupRequest,
        open: (BackupSong) -> OpenBackupSong,
        onProgress: (Int, Long) -> Unit,
    ): WrittenBackup {
        val descriptor = resolver.openFileDescriptor(file, "w") ?: throw FileNotFoundException("Can't open the new backup for writing")
        return ParcelFileDescriptor.AutoCloseOutputStream(descriptor).use { output ->
            // The zip comes in pieces of 512 bytes. The writer closes this only when everything is written.
            val zip = BufferedOutputStream(SyncedOutput(output), BUFFER_BYTES)
            FullBackupWriter(
                limits.names,
                open,
                lyricsOf = lyricsOf,
                maxLyricsFiles = maxLyricsFilesOf(request),
                maxMusicListBytes = request.maxMusicListBytes,
            ).write(zip, request.smallZip, request.songs, onProgress)
        }
    }

    /** With more files than [limits] the zip would be refused, and the songs lost with it. */
    private fun maxLyricsFilesOf(request: FullBackupRequest): Int =
        (limits.maxEntries - request.songs.size - FullBackupPlan.APP_FILES.size).coerceIn(0, MAX_LYRICS_FILES)

    /** The bytes are on the disk before the file counts as whole. */
    private inner class SyncedOutput(private val output: FileOutputStream) : FilterOutputStream(output) {
        // FilterOutputStream would write each byte by itself.
        override fun write(from: ByteArray, at: Int, count: Int) = output.write(from, at, count)

        override fun close() {
            try {
                syncToDisk(output.fd)
            } catch (e: ErrnoException) {
                // A folder app that gives no real file (a cloud folder) can't sync; it saves by itself.
                if (e.errno != OsConstants.EINVAL && e.errno != OsConstants.ENOSYS) throw IOException("The backup did not get to the disk", e)
            }
            output.close()
        }
    }

    /**
     * Returns the size of the zip. A folder that gives no file with places in it (some cloud folders) can't be checked,
     * so a backup there fails: nobody would know whether it is whole.
     */
    private fun check(file: Uri, written: WrittenBackup, maxMusicListBytes: Long): Long {
        val descriptor = resolver.openFileDescriptor(file, "r") ?: throw FileNotFoundException("Can't open the new backup again")
        return descriptor.use {
            FileInputStream(it.fileDescriptor).channel.use { zip ->
                FullBackupCheck(limits, maxMusicListBytes).check(zip, written)
                zip.size()
            }
        }
    }

    /** Returns the name the backup got. Always a free one, as some folder apps replace a file that has the name. */
    private fun publish(target: SongFileTarget, file: Uri, note: FullBackupNote, baseName: String): String {
        val fileName = freeName(baseName, target.names())
        notes.write(note.copy(fileName = fileName, isPublishing = true))
        val published = try {
            target.publish(file, fileName)
        } catch (e: Exception) {
            // Some folder apps rename the file and then report a failure. The backup is whole, so it stays.
            if (hasGotName(target, note, fileName)) return fileName
            throw e
        }
        // Another name (a number for one taken just now) is as good: the backup is whole and nothing was replaced.
        return target.nameOf(published) ?: fileName
    }

    /** The name was free just before, so with the temporary one gone the file under it is this backup. */
    private fun hasGotName(target: SongFileTarget, note: FullBackupNote, fileName: String): Boolean =
        try {
            val names = target.names()
            names.any { comparableFileName(it) == comparableFileName(fileName) } &&
                names.none { note.temporaryName.removeSuffix(ENDING) in it }
        } catch (e: SongFileFailedException) {
            false
        }

    private fun removeHalfFile(target: SongFileTarget, file: Uri?, note: FullBackupNote) {
        val isDeleted = file != null && target.delete(file)
        if (isDeleted || target.removeHalfFile(note.temporaryName) != HalfFile.UNREACHABLE) return notes.forget(note)
        try {
            notes.leaveForCleanup(note)
        } catch (e: IOException) {
            // A full storage: the note from before the first byte is still there and holds the same file.
        }
    }

    private fun endOf(error: IOException, request: FullBackupRequest, target: SongFileTarget, expectedBytes: Long): FullBackupEnd =
        when (SongFileProblem.of(error)) {
            SongFileProblem.NO_SPACE -> noRoom(room.checkWrittenOnce(expectedBytes, request.treeUri))
            SongFileProblem.TOO_LARGE -> FullBackupEnd.CardLimit(expectedBytes)
            else -> if (target.isAvailable()) FullBackupEnd.Failed(error.toString()) else FullBackupEnd.FolderGone
        }

    private fun noRoom(check: SongFileRoomCheck) = FullBackupEnd.NoRoom(check.neededBytes, check.freeBytes)

    private fun baseNameNow(): String = "full-backup-" + SimpleDateFormat("yyyy-MM-dd-HHmm", Locale.ROOT).format(Date(nowMs()))

    companion object {
        private const val ENDING = ".zip"
        private const val BUFFER_BYTES = 256 * 1024

        /** Level 0 adds a few bytes to each piece of a song: 16 KB to 100 MB, measured on a computer. This leaves a margin. */
        private const val SONG_BYTES_PER_ADDED_BYTE = 1_000

        /** A song's name three times in the zip, its numbers, and its place in the list of songs. */
        private const val BYTES_PER_SONG = 1_000L

        /** An estimate for the usual lyrics file. The real sizes would need a look into every folder first. */
        private const val LYRICS_BYTES_PER_SONG = 5_000L
        private const val MAX_LYRICS_FILES = 50_000

        /** The size of the whole zip, rather a little too large than too small. */
        internal fun expectedBytesOf(request: FullBackupRequest): Long =
            request.songBytes + request.songBytes / SONG_BYTES_PER_ADDED_BYTE +
                request.songs.size * (BYTES_PER_SONG + LYRICS_BYTES_PER_SONG) + request.smallZip.length()

        /** "name.zip", or the first free one of "name-2.zip", "name-3.zip" and so on. */
        internal fun freeName(baseName: String, taken: List<String>): String {
            val names = taken.mapTo(HashSet(), ::comparableFileName)
            return (sequenceOf(baseName) + generateSequence(2) { it + 1 }.map { "$baseName-$it" })
                .map { it + ENDING }.first { comparableFileName(it) !in names }
        }
    }
}
