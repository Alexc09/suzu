package dev.musicplayer.music_player.tageditor

import android.content.ContentResolver
import android.content.ContentUris
import android.net.Uri
import android.os.Environment
import android.os.storage.StorageManager
import android.provider.MediaStore
import java.io.File
import java.io.FileOutputStream
import java.io.IOException

/** [SongFileStore] through the media store (`content://media/external/audio/media/<id>`). */
class MediaStoreSongFileStore(
    private val resolver: ContentResolver,
    private val storage: StorageManager,
) : SongFileStore {

    override fun find(mediaStoreId: Long): SongFileInfo? {
        val columns = arrayOf(
            MediaStore.MediaColumns.DISPLAY_NAME,
            @Suppress("DEPRECATION") MediaStore.MediaColumns.DATA,
            MediaStore.MediaColumns.SIZE,
        )
        resolver.query(uriOf(mediaStoreId), columns, null, null, null)?.use { cursor ->
            if (!cursor.moveToFirst()) return null
            return SongFileInfo(
                mediaStoreId = mediaStoreId,
                displayName = cursor.getString(0) ?: return null,
                dataPath = cursor.getString(1) ?: return null,
                sizeBytes = cursor.getLong(2),
            )
        }
        return null
    }

    override fun isStorageWritable(song: SongFileInfo): Boolean =
        storage.getStorageVolume(File(song.dataPath))?.state == Environment.MEDIA_MOUNTED

    override fun copyInto(song: SongFileInfo, target: File) {
        val input = resolver.openInputStream(uriOf(song.mediaStoreId)) ?: throw IOException("no input stream")
        input.use { source -> target.outputStream().use { source.copyTo(it) } }
    }

    override fun overwrite(song: SongFileInfo, source: File): Long {
        val uri = uriOf(song.mediaStoreId)
        val pfd = resolver.openFileDescriptor(uri, "rwt") ?: throw IOException("no descriptor")
        pfd.use {
            FileOutputStream(it.fileDescriptor).use { out ->
                source.inputStream().use { input -> input.copyTo(out) }
                out.flush()
                it.fileDescriptor.sync()
            }
        }
        return resolver.openFileDescriptor(uri, "r")?.use { it.statSize } ?: -1L
    }

    companion object {
        fun uriOf(mediaStoreId: Long): Uri =
            ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)
    }
}
