package dev.musicplayer.music_player.fullbackup

import android.content.ContentResolver
import android.os.ParcelFileDescriptor
import android.system.ErrnoException
import dev.musicplayer.music_player.songfile.SongStamp
import dev.musicplayer.music_player.songfile.stampOf
import dev.musicplayer.music_player.songwrite.SongsBeingWritten
import dev.musicplayer.music_player.tageditor.MediaStoreSongFileStore
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream

/** Opens the phone's songs for a full backup, for reading only. */
class BackupSongFiles(
    private val resolver: ContentResolver,
    private val beingWritten: SongsBeingWritten = SongsBeingWritten.inThisProcess,
) {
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
}
