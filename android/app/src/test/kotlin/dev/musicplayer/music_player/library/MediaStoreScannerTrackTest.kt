package dev.musicplayer.music_player.library

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.provider.MediaStore
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** Android's media store with one song for each number in [tracks]. */
class TracksProvider : ContentProvider() {
    override fun query(uri: Uri, projection: Array<String>?, s: String?, a: Array<String>?, o: String?): Cursor {
        val cursor = MatrixCursor(projection!!)
        tracks.forEachIndexed { index, track ->
            cursor.addRow(
                projection.map { column ->
                    when (column) {
                        MediaStore.Audio.Media.TRACK -> track
                        MediaStore.Audio.Media.DATA -> "/storage/emulated/0/Music/song $index.mp3"
                        MediaStore.MediaColumns.RELATIVE_PATH -> "Music/"
                        MediaStore.Audio.Media.DISPLAY_NAME, MediaStore.Audio.Media.TITLE -> "song $index"
                        else -> 1L
                    }
                },
            )
        }
        return cursor
    }

    override fun onCreate() = true
    override fun getType(uri: Uri): String? = null
    override fun insert(uri: Uri, values: ContentValues?): Uri? = null
    override fun delete(uri: Uri, s: String?, a: Array<String>?) = 0
    override fun update(uri: Uri, values: ContentValues?, s: String?, a: Array<String>?) = 0

    companion object {
        val tracks = listOf<Long?>(null, 0, 3, 2003, 2000)
    }
}

/** The disc stays in the track number, so that the discs of an album can be told apart. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class MediaStoreScannerTrackTest {
    @Test
    fun theDiscStaysAndADiscAloneIsNoTrack() {
        Robolectric.setupContentProvider(TracksProvider::class.java, MediaStore.AUTHORITY)
        val resolver = ApplicationProvider.getApplicationContext<Context>().contentResolver
        val songs = MediaStoreScanner(resolver).scanSongs(listOf("/storage/emulated/0/Music"))
        assertEquals(listOf(null, null, 3L, 2003L, null), songs.map { it.trackNumber })
    }
}
