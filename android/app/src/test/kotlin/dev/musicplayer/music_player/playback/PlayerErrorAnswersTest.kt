package dev.musicplayer.music_player.playback

import android.content.Context
import android.content.pm.ProviderInfo
import android.os.Looper
import android.provider.MediaStore
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.session.MediaSession
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.sound.FalseFloatException
import dev.musicplayer.music_player.sound.PlaybackUnfrozenException
import java.io.File
import java.io.IOException
import java.lang.reflect.Modifier
import java.util.concurrent.TimeUnit
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowLog
import org.robolectric.util.ReflectionHelpers

/** Which answer the service gives to each kind of player error, and which one wins when two fit. */
@RunWith(RobolectricTestRunner::class)
@Config(shadows = [OpenFileSizes::class])
class PlayerErrorAnswersTest {
    @get:Rule
    val temp = TemporaryFolder()

    private enum class Answer {
        /** Loads the song again and goes on where it was; the user hears of nothing. */
        SAME_PLACE,

        /** Opens the song's new file; the user hears of nothing. */
        NEW_FILE,

        /** Goes on with the next song, and the app says so. */
        SKIP,

        /** Stays at the song, and the app says that it can't be played. */
        STOP,
    }

    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val mainLooper = shadowOf(Looper.getMainLooper())
    private val failures = mutableListOf<SongFailure>()
    private val failureListener = PlaybackFailures.Listener { failures += it }
    private lateinit var service: ServiceController<PlaybackService>
    private lateinit var player: Player

    @Before
    fun setUp() {
        forgetStores()
        PlainSongFiles.files.clear()
        for (id in 101L..103L) PlainSongFiles.files[id] = File(temp.root, "$id.m4a").also { it.writeBytes(PlainMp4.silence(300, RATE)) }
        Robolectric.buildContentProvider(PlainSongFiles::class.java)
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

    /** Songs 1 to 3 as a new queue, paused in the one at [index]. */
    private fun startIn(index: Int = 0) {
        val songs = CarTestKit.songs.take(3).map { LibrarySongItem.of(AppLanguage.inThisProcess(context), it) }
        player.setMediaItems(songs, index, PLACE_MS)
        player.prepare()
        val endAt = System.nanoTime() + TimeUnit.SECONDS.toNanos(15)
        while (player.playbackState != Player.STATE_READY) {
            check(System.nanoTime() < endAt) { "The song did not load: $failures" }
            mainLooper.idleFor(5, TimeUnit.MILLISECONDS)
            Thread.sleep(2)
        }
    }

    /** Another app writes over the file of the first song: the same file, other bytes. */
    private fun replaceFirstFile(seconds: Int) = PlainSongFiles.files.getValue(101).writeBytes(PlainMp4.silence(seconds, RATE))

    /** Hands the error to the service, as the player does, and tells what the service did. */
    private fun answerTo(errorCode: Int, cause: Throwable? = IllegalStateException("made up")): Answer {
        val index = player.currentMediaItemIndex
        val failuresBefore = failures.size
        ShadowLog.clear()
        ReflectionHelpers.getField<Player.Listener>(service.get(), "failureListener")
            .onPlayerError(PlaybackException("test", cause, errorCode))
        val told = failures.drop(failuresBefore)
        if (told.isEmpty()) {
            assertEquals("the same song", index, player.currentMediaItemIndex)
            val isNewFile = ShadowLog.getLogs().any { "file is another one now" in it.msg.orEmpty() }
            assertEquals("loads again", Player.STATE_BUFFERING, player.playbackState)
            if (!isNewFile) assertEquals(PLACE_MS, player.currentPosition)
            return if (isNewFile) Answer.NEW_FILE else Answer.SAME_PLACE
        }
        assertEquals("told once, of the song that failed", listOf(index + 1L), told.map { it.songId })
        if (!told.single().isSkipped) {
            assertEquals(index, player.currentMediaItemIndex)
            return Answer.STOP
        }
        assertEquals(index + 1, player.currentMediaItemIndex)
        assertEquals("from its start", 0L, player.currentPosition)
        return Answer.SKIP
    }

    private fun allErrorCodes(): List<Int> = PlaybackException::class.java.fields
        .filter { it.name.startsWith("ERROR_CODE_") && Modifier.isStatic(it.modifiers) && it.type == Int::class.javaPrimitiveType }
        .map { it.getInt(null) }

    @Test
    fun onlyErrorsOfADecoderOrOutputOpenTheSongAgainAndAllOthersSkipIt() {
        val codes = allErrorCodes()
        assertTrue("all of Media3's codes: $codes", codes.size > 30 && codes.containsAll(MENDED_ERRORS))
        for (code in codes) {
            startIn()
            val name = PlaybackException.getErrorCodeName(code)
            if (code in MENDED_ERRORS) assertEquals(name, Answer.SAME_PLACE, answerTo(code))
            assertEquals(name, Answer.SKIP, answerTo(code))
        }
    }

    @Test
    fun theLastSongStopsInsteadOfASkip() {
        for (code in listOf(PlaybackException.ERROR_CODE_IO_FILE_NOT_FOUND, PlaybackException.ERROR_CODE_TIMEOUT)) {
            startIn(index = 2)
            assertEquals(Answer.STOP, answerTo(code))
        }
        player.repeatMode = Player.REPEAT_MODE_ALL
        startIn(index = 2)
        ReflectionHelpers.getField<Player.Listener>(service.get(), "failureListener")
            .onPlayerError(PlaybackException("test", null, PlaybackException.ERROR_CODE_IO_FILE_NOT_FOUND))
        assertEquals("repeat all goes on with the first", 0, player.currentMediaItemIndex)
        assertEquals(SongFailure(3, isSkipped = true), failures.last())
    }

    @Test
    fun anUnfrozenSongGoesOnOnceAndIsSkippedWhenItFreezesAgain() {
        startIn()
        val frozen = IOException("around it", PlaybackUnfrozenException())
        assertEquals(Answer.SAME_PLACE, answerTo(PlaybackException.ERROR_CODE_UNSPECIFIED, frozen))
        assertEquals(Answer.SKIP, answerTo(PlaybackException.ERROR_CODE_UNSPECIFIED, frozen))
        startIn()
        assertEquals("a new play", Answer.SAME_PLACE, answerTo(PlaybackException.ERROR_CODE_UNSPECIFIED, frozen))
    }

    @Test
    fun falseFloatSoundGoesOnEveryTime() {
        startIn()
        repeat(5) {
            assertEquals(Answer.SAME_PLACE, answerTo(PlaybackException.ERROR_CODE_DECODING_FAILED, FalseFloatException("made up")))
        }
    }

    /** The two that Suzu throws itself have their own count: they leave the one try of the others. */
    @Test
    fun anUnfrozenSongStillHasItsTryForADecoderError() {
        startIn()
        assertEquals(Answer.SAME_PLACE, answerTo(PlaybackException.ERROR_CODE_DECODING_FAILED, PlaybackUnfrozenException()))
        assertEquals(Answer.SAME_PLACE, answerTo(PlaybackException.ERROR_CODE_DECODING_FAILED, FalseFloatException("made up")))
        assertEquals(Answer.SAME_PLACE, answerTo(PlaybackException.ERROR_CODE_DECODING_FAILED))
        assertEquals(Answer.SKIP, answerTo(PlaybackException.ERROR_CODE_DECODING_FAILED))
    }

    @Test
    fun aChangedFileIsOpenedAgainOnceAfterAnyError() {
        for (code in listOf(PlaybackException.ERROR_CODE_PARSING_CONTAINER_MALFORMED, PlaybackException.ERROR_CODE_DECODING_FAILED)) {
            replaceFirstFile(seconds = 300)
            startIn()
            replaceFirstFile(seconds = 40)
            assertEquals(Answer.NEW_FILE, answerTo(code))
            assertEquals("one try for both reasons together", Answer.SKIP, answerTo(code))
        }
    }

    @Test
    fun aFreezeAndFalseFloatWinOverAChangedFile() {
        for (cause in listOf(PlaybackUnfrozenException(), FalseFloatException("made up"))) {
            replaceFirstFile(seconds = 300)
            startIn()
            replaceFirstFile(seconds = 40)
            assertEquals("$cause", Answer.SAME_PLACE, answerTo(PlaybackException.ERROR_CODE_UNSPECIFIED, cause))
        }
    }

    @Test
    fun onlyAStuckPlayerWritesItsStackToTheLog() {
        startIn()
        answerTo(PlaybackException.ERROR_CODE_TIMEOUT)
        assertTrue(ShadowLog.getLogsForTag(PlaybackWatchdog.TAG).any { "Media3 says the player is stuck: made up" in it.msg })
        startIn()
        answerTo(PlaybackException.ERROR_CODE_DECODING_FAILED)
        assertTrue(ShadowLog.getLogsForTag(PlaybackWatchdog.TAG).isEmpty())
    }

    private companion object {
        const val RATE = 8_000
        const val PLACE_MS = 9_000L

        val MENDED_ERRORS = listOf(
            PlaybackException.ERROR_CODE_DECODER_INIT_FAILED,
            PlaybackException.ERROR_CODE_DECODING_FAILED,
            PlaybackException.ERROR_CODE_DECODING_RESOURCES_RECLAIMED,
            PlaybackException.ERROR_CODE_AUDIO_TRACK_INIT_FAILED,
            PlaybackException.ERROR_CODE_AUDIO_TRACK_WRITE_FAILED,
        )
    }
}
