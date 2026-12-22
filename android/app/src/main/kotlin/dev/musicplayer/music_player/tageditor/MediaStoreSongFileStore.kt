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
import java.io.InputStream

/** [SongFileStore] through the media store (`content://media/external/audio/media/<id>`). */
class MediaStoreSongFileStore(
    private val resolver: ContentResolver,
    private val storage: StorageManager,
) : SongFileStore {

    override fun find(mediaStoreId: Long): SongFileInfo? = query(uriOf(mediaStoreId), null, null)

    @Suppress("DEPRECATION")
    override fun findByPath(dataPath: String): SongFileInfo? = query(
        MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
        "${MediaStore.MediaColumns.DATA} = ?",
        arrayOf(dataPath),
    )

    private fun query(uri: Uri, selection: String?, arguments: Array<String>?): SongFileInfo? {
        val columns = arrayOf(
            MediaStore.MediaColumns.DISPLAY_NAME,
            @Suppress("DEPRECATION") MediaStore.MediaColumns.DATA,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns._ID,
        )
        resolver.query(uri, columns, selection, arguments, null)?.use { cursor ->
            if (!cursor.moveToFirst()) return null
            return SongFileInfo(
                mediaStoreId = cursor.getLong(3),
                displayName = cursor.getString(0) ?: return null,
                dataPath = cursor.getString(1) ?: return null,
                sizeBytes = cursor.getLong(2),
            )
        }
        return null
    }

    override fun isStorageWritable(song: SongFileInfo): Boolean =
        storage.getStorageVolume(File(song.dataPath))?.state == Environment.MEDIA_MOUNTED

    override fun open(song: SongFileInfo): InputStream =
        resolver.openInputStream(uriOf(song.mediaStoreId)) ?: throw IOException("no input stream")

    override fun checkWritable(song: SongFileInfo) {
        // Without "t": nothing is cut off.
        val pfd = resolver.openFileDescriptor(uriOf(song.mediaStoreId), "rw") ?: throw IOException("no descriptor")
        pfd.close()
    }

    override fun overwrite(song: SongFileInfo, source: File) {
        val uri = uriOf(song.mediaStoreId)
        val pfd = resolver.openFileDescriptor(uri, "rwt") ?: throw IOException("no descriptor")
        pfd.use {
            FileOutputStream(it.fileDescriptor).use { out ->
                source.inputStream().use { input -> input.copyTo(out) }
                out.flush()
                it.fileDescriptor.sync()
            }
        }
    }

    companion object {
        fun uriOf(mediaStoreId: Long): Uri =
            ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)
    }
}
