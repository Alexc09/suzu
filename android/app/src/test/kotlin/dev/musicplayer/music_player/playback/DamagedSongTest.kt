package dev.musicplayer.music_player.playback

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.content.pm.ProviderInfo
import android.database.Cursor
import android.net.Uri
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.songfile.ChapterMp3
import dev.musicplayer.music_player.sound.FalseFloatException
import dev.musicplayer.music_player.sound.PlaybackUnfrozenException
import java.io.File
import java.io.FileNotFoundException
import java.util.concurrent.CopyOnWriteArraySet
import java.util.concurrent.TimeUnit
import dev.musicplayer.music_player.language.AppLanguage
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import org.robolectric.util.ReflectionHelpers

/** What the service does with songs that can't be played. Songs 1 to 5 are [CarTestKit]'s. */
@RunWith(RobolectricTestRunner::class)
class DamagedSongTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val mainLooper = shadowOf(Looper.getMainLooper())
    private val failures = mutableListOf<SongFailure>()
    private val failureListener = PlaybackFailures.Listener { failures += it }
    private lateinit var service: ServiceController<PlaybackService>
    private lateinit var player: Player

    @Before
    fun setUp() {
        forgetStores()
        damaged.clear()
        nestedSong = null
        Robolectric.buildContentProvider(SongFiles::class.java)
            .create(ProviderInfo().apply { authority = MediaStore.AUTHORITY })
        service = Robolectric.buildService(PlaybackService::class.java).create()
        mainLooper.idle()
        player = ReflectionHelpers.getField<MediaSession>(service.get(), "session").player
        PlaybackFailures.inThisProcess.addListener(failureListener)
    }

    @After
    fun tearDown() {
        PlaybackFailures.inThisProcess.removeListener(failureListener)
        service.destroy()
        forgetStores()
    }

    private fun forgetStores() {
        ReflectionHelpers.setStaticField(SavedQueueStore::class.java, "shared", null)
        ReflectionHelpers.setStaticField(CarLibraryStore::class.java, "shared", null)
    }

    private fun setQueue(vararg songIds: Long, isPlaying: Boolean) {
        val songs = songIds.map { id -> CarTestKit.songs.first { it.id == id } }
        player.setMediaItems(songs.map { LibrarySongItem.of(AppLanguage.inThisProcess(context), it) }, 0, 0L)
        player.playWhenReady = isPlaying
        player.prepare()
    }

    private fun waitFor(what: String, condition: () -> Boolean) {
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
        while (!condition()) {
            check(System.nanoTime() < endAt) { "Timed out: $what" }
            mainLooper.idleFor(5, TimeUnit.MILLISECONDS)
            Thread.sleep(5)
        }
    }

    @Test
    fun aPausedPlayerSkipsADamagedSongAndStaysPaused() {
        damaged += 1
        setQueue(1, 2, isPlaying = false)
        waitFor("the skip") { player.currentMediaItemIndex == 1 }
        assertFalse("nobody pressed Play", player.playWhenReady)
        assertEquals("loads, ready for Play", Player.STATE_BUFFERING, player.playbackState)
        assertEquals(listOf(SongFailure(1, isSkipped = true)), failures)
    }

    @Test
    fun aPlayingPlayerSkipsADamagedSongAndPlaysOn() {
        damaged += 1
        setQueue(1, 2, isPlaying = true)
        waitFor("the skip") { player.currentMediaItemIndex == 1 }
        assertTrue(player.playWhenReady)
        assertEquals(listOf(SongFailure(1, isSkipped = true)), failures)
    }

    @Test
    fun aSongWithChaptersInsideEachOtherWithoutEndIsSkippedToo() {
        damaged += 1
        val song = File.createTempFile("nested", ".mp3", context.cacheDir).apply { writeBytes(ChapterMp3.nested()) }
        nestedSong = song
        setQueue(1, 2, isPlaying = true)
        waitFor("the skip") { player.currentMediaItemIndex == 1 }
        assertEquals(listOf(SongFailure(1, isSkipped = true)), failures)
        song.delete()
    }

    @Test
    fun aSongThatGoesOnAfterAFixStaysPausedOrPlaying() {
        for (cause in listOf(PlaybackUnfrozenException(), FalseFloatException("test"))) {
            for (isPlaying in listOf(false, true)) {
                setQueue(2, 3, isPlaying = isPlaying)
                mainLooper.idle()
                val listener = ReflectionHelpers.getField<Player.Listener>(service.get(), "failureListener")
                listener.onPlayerError(PlaybackException("test", cause, PlaybackException.ERROR_CODE_UNSPECIFIED))
                mainLooper.idle()
                assertEquals("$cause", isPlaying, player.playWhenReady)
                assertEquals(0, player.currentMediaItemIndex)
            }
        }
        assertTrue(failures.isEmpty())
    }

    @Test
    fun aNewQueueGoesPastItsDamagedSongAfterAWholeListFailed() {
        damaged += listOf(1, 2, 3)
        setQueue(1, 2, 3, isPlaying = true)
        waitFor("the end of the list") { failures.size == 3 }
        assertEquals("nothing left to skip to", false, failures.last().isSkipped)

        setQueue(1, 5, isPlaying = true)
        waitFor("the new list's first song") { failures.size == 4 }
        assertEquals(SongFailure(1, isSkipped = true), failures.last())
        assertEquals(1, player.currentMediaItemIndex)
    }

    @Test
    fun aListOfDamagedSongsOnRepeatStillStops() {
        damaged += listOf(1, 2, 3)
        player.repeatMode = Player.REPEAT_MODE_ALL
        setQueue(1, 2, 3, isPlaying = true)
        waitFor("the last try") { failures.any { !it.isSkipped } }
        assertEquals(3, failures.size)
    }

    /** The error is handed to the service: no decoder or output runs in these tests. */
    private fun fail(errorCode: Int) {
        ReflectionHelpers.getField<Player.Listener>(service.get(), "failureListener")
            .onPlayerError(PlaybackException("test", IllegalStateException("queueInputBuffer"), errorCode))
        mainLooper.idle()
    }

    private fun startIn(positionMs: Long, isPlaying: Boolean) {
        setQueue(2, 3, 5, isPlaying = isPlaying)
        player.seekTo(positionMs)
        mainLooper.idle()
    }

    @Test
    fun aDecoderOrOutputErrorOpensTheSongAgainAtTheSamePlaceOnce() {
        val history = PlayHistoryInbox.inThisProcess(context)
        for (errorCode in MENDED_ERRORS) {
            for (isPlaying in listOf(false, true)) {
                startIn(19_635, isPlaying)
                player.setPlaybackSpeed(1.5f)
                val playsBefore = history.waiting(Int.MAX_VALUE).size

                fail(errorCode)
                assertEquals("$errorCode", 0, player.currentMediaItemIndex)
                assertEquals(19_635L, player.currentPosition)
                assertEquals(isPlaying, player.playWhenReady)
                assertEquals(1.5f, player.playbackParameters.speed)
                assertEquals(3, player.mediaItemCount)
                assertEquals("nothing to tell the user", emptyList<SongFailure>(), failures)
                assertEquals("still the same play", playsBefore, history.waiting(Int.MAX_VALUE).size)

                fail(errorCode)
                assertEquals("$errorCode", 1, player.currentMediaItemIndex)
                assertEquals(isPlaying, player.playWhenReady)
                assertEquals(listOf(SongFailure(2, isSkipped = true)), failures)
                assertEquals("one play in all", playsBefore + 1, history.waiting(Int.MAX_VALUE).size)
                failures.clear()
            }
        }
    }

    @Test
    fun aFileThatCantBeReadIsNotTriedAgain() {
        for (errorCode in listOf(
            PlaybackException.ERROR_CODE_IO_FILE_NOT_FOUND,
            PlaybackException.ERROR_CODE_IO_NO_PERMISSION,
            PlaybackException.ERROR_CODE_PARSING_CONTAINER_MALFORMED,
            PlaybackException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
        )) {
            startIn(0, isPlaying = true)
            fail(errorCode)
            assertEquals("$errorCode", 1, player.currentMediaItemIndex)
        }
    }

    @Test
    fun aSongThatFailsAgainOnRepeatOneIsSkippedToo() {
        player.repeatMode = Player.REPEAT_MODE_ONE
        startIn(19_635, isPlaying = true)
        fail(PlaybackException.ERROR_CODE_DECODING_FAILED)
        fail(PlaybackException.ERROR_CODE_DECODING_FAILED)
        assertEquals(1, player.currentMediaItemIndex)
    }

    private fun setPlaying(isPlaying: Boolean) =
        ReflectionHelpers.getField<Player.Listener>(service.get(), "failureListener").onIsPlayingChanged(isPlaying)

    @Test
    fun aSecondErrorFarIntoALongSongOpensItAgainToo() {
        for (repeatMode in listOf(Player.REPEAT_MODE_OFF, Player.REPEAT_MODE_ONE, Player.REPEAT_MODE_ALL)) {
            player.repeatMode = repeatMode
            startIn(19_635, isPlaying = true)
            setPlaying(true)
            repeat(3) {
                fail(PlaybackException.ERROR_CODE_AUDIO_TRACK_WRITE_FAILED)
                assertEquals("played well for a minute before", 0, player.currentMediaItemIndex)
                mainLooper.idleFor(61, TimeUnit.SECONDS)
            }
            assertEquals(emptyList<SongFailure>(), failures)

            // A damaged place: it plays for a moment after each opening.
            fail(PlaybackException.ERROR_CODE_DECODING_FAILED)
            mainLooper.idleFor(5, TimeUnit.SECONDS)
            fail(PlaybackException.ERROR_CODE_DECODING_FAILED)
            assertEquals(1, player.currentMediaItemIndex)
            assertEquals(listOf(SongFailure(2, isSkipped = true)), failures)
            failures.clear()
        }
    }

    @Test
    fun aMinuteOfPauseGivesNoNewTry() {
        startIn(19_635, isPlaying = true)
        setPlaying(true)
        fail(PlaybackException.ERROR_CODE_DECODING_FAILED)
        setPlaying(false)
        mainLooper.idleFor(5, TimeUnit.MINUTES)
        fail(PlaybackException.ERROR_CODE_DECODING_FAILED)
        assertEquals(1, player.currentMediaItemIndex)
    }

    @Test
    fun aListOfSongsThatStartAndThenFailStopsOnRepeatToo() {
        player.repeatMode = Player.REPEAT_MODE_ALL
        startIn(0, isPlaying = true)
        var errors = 0
        while (failures.none { !it.isSkipped } && errors < 100) {
            // The song starts to play before its decoder fails.
            ReflectionHelpers.getField<Player.Listener>(service.get(), "failureListener").onIsPlayingChanged(true)
            fail(PlaybackException.ERROR_CODE_DECODING_FAILED)
            errors++
        }
        assertEquals("two tries for each of the three songs", 6, errors)
        assertEquals(listOf(2L, 3L, 5L), failures.map { it.songId })
    }

    /** Songs in [damaged] can't be read, or are the [nestedSong]; the others stay loading, so none fails or ends. */
    class SongFiles : ContentProvider() {
        override fun onCreate() = true

        override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
            val mediaStoreId = uri.lastPathSegment!!.toLong()
            if (CarTestKit.songs.first { it.mediaStoreId == mediaStoreId }.id !in damaged) {
                try {
                    Thread.sleep(TimeUnit.SECONDS.toMillis(30))
                } catch (_: InterruptedException) {
                    Thread.currentThread().interrupt()
                }
            }
            nestedSong?.let { return ParcelFileDescriptor.open(it, ParcelFileDescriptor.MODE_READ_ONLY) }
            throw FileNotFoundException("Damaged")
        }

        override fun query(uri: Uri, c: Array<String>?, w: String?, a: Array<String>?, o: String?): Cursor? = null

        override fun getType(uri: Uri): String? = null

        override fun insert(uri: Uri, values: ContentValues?): Uri? = null

        override fun delete(uri: Uri, where: String?, args: Array<String>?) = 0

        override fun update(uri: Uri, values: ContentValues?, where: String?, args: Array<String>?) = 0
    }

    private companion object {
        val damaged = CopyOnWriteArraySet<Long>()

        @Volatile
        var nestedSong: File? = null

        val MENDED_ERRORS = listOf(
            PlaybackException.ERROR_CODE_DECODER_INIT_FAILED,
            PlaybackException.ERROR_CODE_DECODING_FAILED,
            PlaybackException.ERROR_CODE_DECODING_RESOURCES_RECLAIMED,
            PlaybackException.ERROR_CODE_AUDIO_TRACK_INIT_FAILED,
            PlaybackException.ERROR_CODE_AUDIO_TRACK_WRITE_FAILED,
        )
    }
}
