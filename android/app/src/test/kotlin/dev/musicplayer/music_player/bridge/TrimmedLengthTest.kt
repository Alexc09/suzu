package dev.musicplayer.music_player.bridge

import android.content.ContentProvider
import android.content.ContentValues
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.provider.MediaStore
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.songwrite.FakeRescuedSongs
import dev.musicplayer.music_player.songwrite.FakeSongFileStore
import dev.musicplayer.music_player.songwrite.SafeSongWrite
import dev.musicplayer.music_player.songwrite.SongWriteNotes
import dev.musicplayer.music_player.tageditor.MediaRescan
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import dev.musicplayer.music_player.trim.CutLength
import dev.musicplayer.music_player.trim.DecoderTrimAudio
import dev.musicplayer.music_player.trim.PartDecoder
import dev.musicplayer.music_player.trim.SafeTrim
import dev.musicplayer.music_player.trim.SongCutter
import dev.musicplayer.music_player.trim.TrimPreview
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowContentResolver
import java.nio.ByteBuffer

/** Flutter hears how long the cut song really is, not what Android guesses from an MP3 without a length header. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], shadows = [TagSaveAnswerTest.NoScanner::class])
class TrimmedLengthTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val song = FakeSongFileStore(ByteArray(100) { it.toByte() })

    private fun trim(isReadAgain: Boolean = true): TrimResult {
        val activity = Robolectric.buildActivity(TagSaveAnswerTest.MayWrite::class.java).get()
        ShadowContentResolver.registerProviderInternal(MediaStore.AUTHORITY, GuessingMediaStore { isReadAgain && song.overwriteCount > 0 })
        val workDir = temp.newFolder()
        val cutter = SongCutter { source, target, _ ->
            source.copyTo(target, overwrite = true)
            CutLength(CUT_MS, precisionMs = 0)
        }
        val safeTrim = SafeTrim(
            song,
            { cutter },
            { file -> if (file.parentFile == workDir) CUT_MS else SONG_MS },
            SafeSongWrite(song, SongWriteNotes(temp.newFolder()), FakeRescuedSongs()),
            workDir,
        ) { Long.MAX_VALUE }
        val bridge = TrimBridge(
            activity.contentResolver,
            DecoderTrimAudio(AudioDecoder(activity, mp3 = null), PartDecoder(activity)),
            safeTrim,
            TagWriteAccess(activity),
            MediaRescan(activity),
            TrimEvents(NoFlutter),
            setGestureExclusion = {},
        ) { listener -> TrimPreview(activity, listener) }
        return runBlocking { bridge.trimSong(song.mediaStoreId, SONG_MS - CUT_MS, SONG_MS, SONG_MS, TrimDecoding(1, 1)) }
    }

    @Test
    fun theDecodedLengthWinsOverAndroidsGuess() {
        val result = trim()
        assertNull(result.problem)
        assertEquals(CUT_MS, result.durationMs)
        assertEquals("the rest is the media store's", NEW_SIZE, result.sizeBytes)
        assertEquals("and so is the guess the next scan finds", GUESS_MS, result.androidDurationMs)
    }

    @Test
    fun aMediaStoreThatHasNotReadTheCutFileGivesNoOldFacts() {
        val result = trim(isReadAgain = false)
        assertNull(result.problem)
        assertEquals(CUT_MS, result.durationMs)
        assertEquals(0L, result.sizeBytes)
        assertNull(result.androidDurationMs)
    }

    /** Guesses the length from the file's size, before and after the cut. */
    private class GuessingMediaStore(private val isCut: () -> Boolean) : ContentProvider() {
        override fun onCreate() = true

        override fun query(uri: Uri, projection: Array<out String>?, selection: String?, args: Array<out String>?, sort: String?): Cursor =
            MatrixCursor(projection).apply {
                val row = newRow()
                    .add(MediaStore.MediaColumns.DISPLAY_NAME, "song.mp3")
                    .add(MediaStore.MediaColumns.DATE_MODIFIED, 1_700_000_000L)
                @Suppress("DEPRECATION")
                row.add(MediaStore.MediaColumns.DATA, "/music/song.mp3")
                row.add(MediaStore.Audio.AudioColumns.DURATION, if (isCut()) GUESS_MS else 28_000L)
                row.add(MediaStore.MediaColumns.SIZE, if (isCut()) NEW_SIZE else 100L)
            }

        override fun getType(uri: Uri): String? = null

        override fun insert(uri: Uri, values: ContentValues?): Uri? = null

        override fun update(uri: Uri, values: ContentValues?, selection: String?, args: Array<out String>?) = 0

        override fun delete(uri: Uri, selection: String?, args: Array<out String>?) = 0
    }

    private object NoFlutter : BinaryMessenger {
        override fun send(channel: String, message: ByteBuffer?) = Unit

        override fun send(channel: String, message: ByteBuffer?, callback: BinaryMessenger.BinaryReply?) = Unit

        override fun setMessageHandler(channel: String, handler: BinaryMessenger.BinaryMessageHandler?) = Unit
    }

    private companion object {
        const val SONG_MS = 62_040L
        const val CUT_MS = 59_040L
        const val GUESS_MS = 61_283L
        const val NEW_SIZE = 95L
    }
}
