package dev.musicplayer.music_player.bridge

import android.app.Activity
import android.content.Context
import android.media.MediaScannerConnection
import android.net.Uri
import android.content.pm.PackageManager
import dev.musicplayer.music_player.songwrite.FakeRescuedSongs
import dev.musicplayer.music_player.songwrite.FakeSongFileStore
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.FileTagSnapshot
import dev.musicplayer.music_player.tageditor.MediaRescan
import dev.musicplayer.music_player.tageditor.PictureFiles
import dev.musicplayer.music_player.tageditor.SafeTagWrite
import dev.musicplayer.music_player.tageditor.SongFileInfo
import dev.musicplayer.music_player.tageditor.SongFileStore
import dev.musicplayer.music_player.tageditor.TagLibTagWriter
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import dev.musicplayer.music_player.tageditor.TagWriter
import dev.musicplayer.music_player.playback.SongArtwork
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import java.io.File

/** Flutter hears that a song was saved, also when what comes after the write fails. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [TagSaveAnswerTest.NoScanner::class])
class TagSaveAnswerTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val song = FakeSongFileStore(ByteArray(100) { it.toByte() })
    private var isLookupBroken = false

    /** The media store stops answering once the song is written. */
    private val files = object : SongFileStore by song {
        override fun find(mediaStoreId: Long): SongFileInfo? {
            if (isLookupBroken && song.overwriteCount > 0) throw IllegalStateException("media store gone")
            return song.find(mediaStoreId)
        }
    }

    private val writer = object : TagWriter {
        private var tags = emptyMap<String, List<String>>()
        override fun read(file: File) = FileTagSnapshot(tags, 1000, emptyList())
        override fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean {
            tags = properties
            file.appendText("x")
            return true
        }
    }

    private fun save(): SongTagWriteResult {
        val activity = Robolectric.buildActivity(MayWrite::class.java).get()
        val songWrite = SafeSongWrite(files, SongWriteNotes(temp.newFolder()), FakeRescuedSongs())
        val safeWrite = SafeTagWrite(files, writer, { 1000 }, songWrite, temp.newFolder()) { Long.MAX_VALUE }
        val bridge = TagEditorBridge(
            activity.contentResolver, files, TagLibTagWriter(), safeWrite, TagWriteAccess(activity), MediaRescan(activity),
            PictureFiles(temp.newFolder()),
        )
        return runBlocking { bridge.writeTags(SongTagEdit(song.mediaStoreId, mapOf("TITLE" to listOf("New")))) }
    }

    @Test
    fun aScanThatCanNotStartIsStillASavedSong() {
        val coverBefore = SongArtwork.uriOf(song.mediaStoreId)
        assertNull(save().problem)
        assertNotEquals("the cover is loaded again", coverBefore, SongArtwork.uriOf(song.mediaStoreId))
        assertEquals(1, song.overwriteCount)
    }

    @Test
    fun aLookupThatFailsIsStillASavedSong() {
        isLookupBroken = true
        assertNull(save().problem)
        assertEquals(1, song.overwriteCount)
    }

    class MayWrite : Activity() {
        override fun checkUriPermission(uri: Uri?, pid: Int, uid: Int, modeFlags: Int) = PackageManager.PERMISSION_GRANTED
    }

    @Implements(MediaScannerConnection::class)
    class NoScanner {
        companion object {
            @JvmStatic
            @Implementation
            @Suppress("UNUSED_PARAMETER")
            fun scanFile(context: Context?, paths: Array<String>?, types: Array<String>?, done: MediaScannerConnection.OnScanCompletedListener?) {
                throw SecurityException("no scanner")
            }
        }
    }
}
