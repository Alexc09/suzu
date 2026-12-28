package dev.musicplayer.music_player.fullbackup

import android.content.ContentResolver
import android.content.Context
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.os.storage.StorageManager
import android.system.ErrnoException
import dev.musicplayer.music_player.songfile.SongStamp
import dev.musicplayer.music_player.songfile.stampOf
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
    private val beingWritten: SongsBeingWritten = SongsBeingWritten.inThisProcess,
) {
    constructor(context: Context) : this(context.contentResolver, storageCheckOf(context.getSystemService(StorageManager::class.java)))

    /**
     * For a song that Android doesn't find: true when its storage is in the phone, without the file. A card that was just
     * put back has files that Android has not listed yet.
     */
    fun isDeleted(song: BackupSong): Boolean = isStorageHere(song.path) && !File(song.path).exists()

    /**
     * Waits first while the app itself writes the song. [isStopped] ends that wait with a
     * [java.util.concurrent.CancellationException].
     */
    fun open(song: BackupSong, isStopped: () -> Boolean): OpenBackupSong {
        beingWritten.waitFor(song.mediaStoreId, isStopped)
        val file = resolver.openFileDescriptor(MediaStoreSongFileStore.uriOf(song.mediaStoreId), "r")
            ?: throw FileNotFoundException("Can't open the song")
        return OpenFile(file)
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
