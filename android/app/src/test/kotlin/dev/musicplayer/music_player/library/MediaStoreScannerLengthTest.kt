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

/** Android's media store with one song for each length in [lengths]; null: the file is not read yet. */
class LengthsProvider : ContentProvider() {
    override fun query(uri: Uri, projection: Array<String>?, s: String?, a: Array<String>?, o: String?): Cursor {
        val cursor = MatrixCursor(projection!!)
        lengths.forEachIndexed { index, length ->
            cursor.addRow(
                projection.map { column ->
                    when (column) {
                        MediaStore.Audio.Media.DURATION -> length
                        MediaStore.Audio.Media.DATA -> "/storage/emulated/0/Music/song $index.m4a"
                        MediaStore.MediaColumns.RELATIVE_PATH -> "Music/"
                        MediaStore.Audio.Media.DISPLAY_NAME, MediaStore.Audio.Media.TITLE -> "song $index"
                        MediaStore.Audio.Media.MIME_TYPE -> "audio/mp4"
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
        val lengths = listOf<Long?>(null, 0, 78_000)
    }
}

/** A file in which Android found no length is told apart from one that it has not read yet. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class MediaStoreScannerLengthTest {
    private fun scan(): List<Pair<Long, Boolean>> {
        Robolectric.setupContentProvider(LengthsProvider::class.java, MediaStore.AUTHORITY)
        val resolver = ApplicationProvider.getApplicationContext<Context>().contentResolver
        return MediaStoreScanner(resolver).scanSongs(listOf("/storage/emulated/0/Music"))
            .map { it.durationMs to it.hasNoLength }
    }

    @Test
    fun aLengthOfZeroIsNoLengthAndAnEmptyOneIsNotReadYet() =
        assertEquals(listOf(0L to false, 0L to true, 78_000L to false), scan())

    @Test
    @Config(sdk = [28])
    fun beforeAndroid10ZeroMayAlsoBeAnUnreadableFile() =
        assertEquals(listOf(0L to false, 0L to false, 78_000L to false), scan())
}
