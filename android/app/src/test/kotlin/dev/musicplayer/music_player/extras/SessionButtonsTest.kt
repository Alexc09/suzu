package dev.musicplayer.music_player.extras

import android.media.AudioManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.annotation.OptIn
import androidx.media3.common.MediaItem
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.CommandButton
import androidx.media3.session.MediaSession
import androidx.media3.session.SessionCommand
import androidx.media3.session.SessionResult
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.car.CarTestKit
import dev.musicplayer.music_player.playback.BluetoothResumeGuard
import dev.musicplayer.music_player.playback.KnownSongs
import dev.musicplayer.music_player.playback.PlaybackService
import dev.musicplayer.music_player.playback.PlaybackSessionCallback
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.android.controller.ServiceController
import org.robolectric.shadows.ShadowLooper

/**
 * Like (place 4) and Shuffle (place 5) on the notification and lock screen: what they show,
 * what TalkBack reads, who may tap them, and that a tap goes to the app.
 */
@OptIn(UnstableApi::class) // createTestOnlyControllerInfo
@RunWith(RobolectricTestRunner::class)
class SessionButtonsTest {
    private lateinit var service: ServiceController<PlaybackService>
    private lateinit var session: MediaSession
    private val extras = NowPlayingExtras()
    private val taps = mutableListOf<ExtrasTap>()
    private lateinit var callback: PlaybackSessionCallback

    @Before
    fun setUp() {
        service = Robolectric.buildService(PlaybackService::class.java).create()
        session = service.get().onGetSession(controller(isTrusted = true))!!
        callback = newCallback()
    }

    @After
    fun tearDown() {
        service.destroy()
    }

    @Test
    fun noButtonsWhileTheAppIsNotRunning() {
        assertEquals(emptyList<CommandButton>(), SessionButtons.preferences(extras, SONG_ID, FakeWords))

        extras.connect(taps::add)
        // Connected, but the app has not said anything about the song yet.
        assertEquals(emptyList<CommandButton>(), SessionButtons.preferences(extras, SONG_ID, FakeWords))
    }

    @Test
    fun likeThenShuffleWithTheDesignsTalkBackWords() {
        extras.connect(taps::add)
        extras.update(ExtrasFromApp(SONG_ID, isFavourite = false, shuffle = ShuffleState.OFF, shuffleAfterTap = ShuffleState.RANDOM))

        val (like, shuffle) = SessionButtons.preferences(extras, SONG_ID, FakeWords)

        assertEquals(CommandButton.ICON_HEART_UNFILLED, like.icon)
        assertEquals("Add to Favourites", like.displayName)
        assertEquals(SessionButtons.ACTION_LIKE, like.sessionCommand?.customAction)
        assertEquals(CommandButton.ICON_SHUFFLE_OFF, shuffle.icon)
        assertEquals("Turn shuffle on", shuffle.displayName)
        assertEquals(SessionButtons.ACTION_SHUFFLE, shuffle.sessionCommand?.customAction)
        // After Android's Play, Previous and Next: the overflow places, in this order.
        assertEquals(CommandButton.SLOT_OVERFLOW, like.slots.get(0))
        assertEquals(CommandButton.SLOT_OVERFLOW, shuffle.slots.get(0))
    }

    @Test
    fun onStateShowsTheFilledHeartAndShuffleOn() {
        extras.connect(taps::add)
        extras.update(ExtrasFromApp(SONG_ID, isFavourite = true, shuffle = ShuffleState.RANDOM, shuffleAfterTap = ShuffleState.OFF))

        val (like, shuffle) = SessionButtons.preferences(extras, SONG_ID, FakeWords)

        assertEquals(CommandButton.ICON_HEART_FILLED, like.icon)
        assertEquals("Remove from Favourites", like.displayName)
        assertEquals(CommandButton.ICON_SHUFFLE_ON, shuffle.icon)
        assertEquals("Turn shuffle off", shuffle.displayName)
    }

    @Test
    fun eachShuffleHasItsOwnIconAndTheWordsSayWhatATapDoes() {
        extras.connect(taps::add)
        fun shuffleButton(now: ShuffleState, afterTap: ShuffleState): CommandButton {
            extras.update(ExtrasFromApp(SONG_ID, isFavourite = false, now, afterTap))
            return SessionButtons.preferences(extras, SONG_ID, FakeWords)[1]
        }

        val plain = shuffleButton(ShuffleState.RANDOM, ShuffleState.SIMILARITY)
        assertEquals(CommandButton.ICON_SHUFFLE_ON, plain.icon)
        assertEquals("Shuffle by similarity", plain.displayName)

        val similarity = shuffleButton(ShuffleState.SIMILARITY, ShuffleState.OFF)
        assertEquals(R.drawable.extras_ic_shuffle_similarity, similarity.iconResId)
        assertEquals("Turn shuffle off", similarity.displayName)
    }

    @Test
    fun trustedControllersMayTapTheButtonsUntrustedOnesMayNot() {
        val trusted = callback.onConnectAsync(session, controller(isTrusted = true)).get()
        val untrusted = callback.onConnectAsync(session, controller(isTrusted = false)).get()

        assertTrue(trusted.availableSessionCommands.contains(SessionButtons.LIKE_COMMAND))
        assertTrue(trusted.availableSessionCommands.contains(SessionButtons.SHUFFLE_COMMAND))
        assertTrue(trusted.availableSessionCommands.contains(SessionCommand.COMMAND_CODE_LIBRARY_GET_ITEM))
        assertFalse(untrusted.availableSessionCommands.contains(SessionButtons.LIKE_COMMAND))
        assertEquals(emptyList<CommandButton>(), untrusted.mediaButtonPreferences)
    }

    @Test
    fun theCarGetsNoButtons() {
        val car = callback.onConnectAsync(session, carController()).get()

        assertEquals(emptyList<CommandButton>(), car.mediaButtonPreferences)
    }

    @Test
    fun aTapGoesToTheAppWithThePlayingSong() {
        extras.connect(taps::add)
        session.player.setMediaItem(
            MediaItem.Builder().setMediaId(SONG_ID.toString()).setUri("content://media/external/audio/media/420").build(),
        )
        ShadowLooper.idleMainLooper()

        val liked = callback.onCustomCommand(session, controller(true), SessionButtons.LIKE_COMMAND, Bundle.EMPTY).get()
        val shuffled = callback.onCustomCommand(session, controller(true), SessionButtons.SHUFFLE_COMMAND, Bundle.EMPTY).get()

        assertEquals(SessionResult.RESULT_SUCCESS, liked.resultCode)
        assertEquals(SessionResult.RESULT_SUCCESS, shuffled.resultCode)
        assertEquals(listOf(ExtrasTap.Like(SONG_ID), ExtrasTap.Shuffle), taps)
    }

    @Test
    fun aTapWhileTheAppIsNotRunningChangesNothing() {
        val result = callback.onCustomCommand(session, controller(true), SessionButtons.SHUFFLE_COMMAND, Bundle.EMPTY).get()

        assertEquals(SessionResult.RESULT_ERROR_INVALID_STATE, result.resultCode)
        assertEquals(emptyList<ExtrasTap>(), taps)
    }

    @Test
    fun otherCustomCommandsAreNotSupported() {
        val result = callback.onCustomCommand(session, controller(true), SessionCommand("other", Bundle.EMPTY), Bundle.EMPTY).get()

        assertEquals(SessionResult.RESULT_ERROR_NOT_SUPPORTED, result.resultCode)
    }

    private fun newCallback(): PlaybackSessionCallback {
        val context = ApplicationProvider.getApplicationContext<android.content.Context>()
        val guard = BluetoothResumeGuard(
            context.getSystemService(AudioManager::class.java),
            { 0L },
            Handler(Looper.getMainLooper()),
            isAutoPlayOn = { false },
            onAutoPlay = {},
        )
        val knownSongs = KnownSongs()
        val store = CarTestKit.store(knownSongs).also { it.save(CarTestKit.snapshotJson) }
        return PlaybackSessionCallback(guard, knownSongs::mediaStoreIdOf, CarTestKit.session(store), extras = extras, isRealCarApp = { _, _, _ -> true }, onCarConnected = {})
    }

    private fun controller(isTrusted: Boolean): MediaSession.ControllerInfo =
        MediaSession.ControllerInfo.createTestOnlyControllerInfo(
            if (isTrusted) "dev.musicplayer.music_player" else "com.example.other",
            /* pid= */ 1,
            /* uid= */ if (isTrusted) 10_001 else 10_002,
            /* libraryVersion= */ 0,
            /* interfaceVersion= */ 0,
            isTrusted,
            Bundle.EMPTY,
            /* isPackageNameVerified= */ true,
        )

    private fun carController(): MediaSession.ControllerInfo =
        MediaSession.ControllerInfo.createTestOnlyControllerInfo(
            "com.google.android.projection.gearhead",
            /* pid= */ 2,
            /* uid= */ 10_003,
            /* libraryVersion= */ 0,
            /* interfaceVersion= */ 0,
            /* trusted= */ false,
            Bundle.EMPTY,
            /* isPackageNameVerified= */ true,
        )

    private object FakeWords : SessionButtonWords {
        override val addToFavourites = "Add to Favourites"
        override val removeFromFavourites = "Remove from Favourites"
        override val turnShuffleOn = "Turn shuffle on"
        override val shuffleBySimilarity = "Shuffle by similarity"
        override val turnShuffleOff = "Turn shuffle off"
    }

    private companion object {
        const val SONG_ID = 42L
    }
}
