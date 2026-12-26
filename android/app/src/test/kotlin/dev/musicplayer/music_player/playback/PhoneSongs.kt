package dev.musicplayer.music_player.playback

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import dev.musicplayer.music_player.car.CarSong
import dev.musicplayer.music_player.car.CarTestKit
import java.io.File
import java.io.FileNotFoundException
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

/** The phone's MediaStore in tests: [songs], each with its file. */
class PhoneSongs : ContentProvider() {
    override fun onCreate() = true

    override fun query(uri: Uri, columns: Array<String>?, where: String?, args: Array<String>?, order: String?): Cursor {
        val asked = columns ?: arrayOf(MediaStore.Audio.Media._ID)
        if (MediaStore.Audio.Media.ALBUM_ID in asked) coverQueryCount.incrementAndGet() else songQueryCount.incrementAndGet()
        return MatrixCursor(asked).apply {
            songs.forEach { song -> addRow(asked.map { valueOf(song, it) }) }
        }
    }

    private fun valueOf(song: CarSong, column: String): Any? {
        val path = requireNotNull(song.path)
        return when (column) {
            MediaStore.Audio.Media._ID -> song.mediaStoreId
            MediaStore.MediaColumns.RELATIVE_PATH -> path.substringBeforeLast('/') + "/"
            MediaStore.MediaColumns.DISPLAY_NAME -> path.substringAfterLast('/')
            MediaStore.MediaColumns.DATA -> "$storageRoot/$path"
            else -> null
        }
    }

    /**
     * Without a file in [files] it stays loading until the player lets go: a song that fails would
     * skip to the next one.
     */
    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        files[uri.lastPathSegment?.toLongOrNull()]?.let {
            return ParcelFileDescriptor.open(it, ParcelFileDescriptor.MODE_READ_ONLY)
        }
        try {
            Thread.sleep(TimeUnit.SECONDS.toMillis(30))
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
        }
        throw FileNotFoundException("No sound in this test")
    }

    override fun getType(uri: Uri): String? = null

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null

    override fun delete(uri: Uri, where: String?, args: Array<String>?) = 0

    override fun update(uri: Uri, values: ContentValues?, where: String?, args: Array<String>?) = 0

    companion object {
        var songs = CarTestKit.songs

        /** Sound by MediaStore id, for the few tests that open a song. */
        val files = mutableMapOf<Long?, File>()

        /** Looks at which songs are on the phone. */
        val songQueryCount = AtomicInteger()

        /** Looks for a song's album, to get its picture. */
        val coverQueryCount = AtomicInteger()

        @Suppress("DEPRECATION") // As the scanner does before Android 10.
        private val storageRoot get() = Environment.getExternalStorageDirectory().absolutePath
    }
}
