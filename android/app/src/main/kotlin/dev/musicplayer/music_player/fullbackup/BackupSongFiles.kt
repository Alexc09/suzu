package dev.musicplayer.music_player.fullbackup

import android.content.ContentResolver
import android.content.Context
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.os.storage.StorageManager
import android.system.ErrnoException
import dev.musicplayer.music_player.songfile.SongStamp
import dev.musicplayer.music_player.songfile.isSameFileName
import dev.musicplayer.music_player.songfile.stampOf
import dev.musicplayer.music_player.songwrite.FileSum
import dev.musicplayer.music_player.songwrite.SongWriteNote
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import dev.musicplayer.music_player.songwrite.SongsBeingWritten
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream

/** Opens the phone's songs for a full backup, for reading only. */
class BackupSongFiles(
    private val resolver: ContentResolver,
    /** Whether the phone or card that a path is on can be read now. */
    private val isStorageHere: (path: String) -> Boolean,
    private val writeNotes: SongWriteNotes,
    private val beingWritten: SongsBeingWritten = SongsBeingWritten.inThisProcess,
) {
    constructor(context: Context) : this(
        context.contentResolver,
        storageCheckOf(context.getSystemService(StorageManager::class.java)),
        SongWriteNotes.of(context),
    )

    /**
     * For a song that Android doesn't find: true when its storage is in the phone, without the file. A card that was just
     * put back has files that Android has not listed yet.
     */
    fun isDeleted(song: BackupSong): Boolean = isStorageHere(song.path) && !File(song.path).exists()

    /**
     * Waits first while the app itself writes the song. [isStopped] ends that wait with a
     * [java.util.concurrent.CancellationException]. Of a song that an earlier write left cut off, the whole copy that
     * the app keeps is opened (SafeSongWrite), and without one the song can't be opened.
     */
    fun open(song: BackupSong, isStopped: () -> Boolean): OpenBackupSong {
        beingWritten.waitFor(song.mediaStoreId, isStopped)
        val note = writeNotes.all().firstOrNull { isSameFileName(it.dataPath, song.path) }
        if (note != null && !isWhole(song, note)) return OpenFile(copyFrom(note))
        return OpenFile(openFile(song))
    }

    private fun openFile(song: BackupSong): ParcelFileDescriptor =
        resolver.openFileDescriptor(MediaStoreSongFileStore.uriOf(song.mediaStoreId), "r")
            ?: throw FileNotFoundException("Can't open the song")

    /** Whether the song holds all of its old or its new bytes. */
    private fun isWhole(song: BackupSong, note: SongWriteNote): Boolean =
        try {
            FileSum.of(ParcelFileDescriptor.AutoCloseInputStream(openFile(song))).let { it == note.original || it == note.new }
        } catch (e: IOException) {
            false
        } catch (e: SecurityException) {
            false
        }

    private fun copyFrom(note: SongWriteNote): ParcelFileDescriptor {
        val copy = writeNotes.originalOf(note)
        // Opened first: when the user puts the song back meanwhile, the copy is deleted but can still be read.
        val file = ParcelFileDescriptor.open(copy, ParcelFileDescriptor.MODE_READ_ONLY)
        try {
            if (FileSum.of(copy.inputStream()) != note.original) throw IOException("The song is cut off, and so is its copy")
        } catch (e: IOException) {
            file.close()
            throw e
        }
        return file
    }

    private class OpenFile(private val file: ParcelFileDescriptor) : OpenBackupSong {
        override val input: InputStream = ParcelFileDescriptor.AutoCloseInputStream(file)

        override fun stamp(): SongStamp =
            try {
                stampOf(file.fileDescriptor)
            } catch (e: ErrnoException) {
                throw IOException("The song's size can't be read", e)
            }

        override fun close() = input.close()
    }

    private companion object {
        val READABLE = setOf(Environment.MEDIA_MOUNTED, Environment.MEDIA_MOUNTED_READ_ONLY)

        fun storageCheckOf(storage: StorageManager) = { path: String -> storage.getStorageVolume(File(path))?.state in READABLE }
    }
}
