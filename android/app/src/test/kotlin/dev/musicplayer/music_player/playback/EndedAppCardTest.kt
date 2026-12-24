package dev.musicplayer.music_player.playback

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.ContextWrapper
import android.content.Intent
import android.graphics.drawable.Icon
import android.view.KeyEvent
import androidx.media3.session.DefaultMediaNotificationProvider
import androidx.media3.session.R
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.extras.ExtrasFromApp
import dev.musicplayer.music_player.extras.NowPlayingExtras
import dev.musicplayer.music_player.extras.SessionButtonWords
import dev.musicplayer.music_player.extras.SessionButtons
import dev.musicplayer.music_player.extras.ShuffleState
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.android.controller.ServiceController
import org.robolectric.annotation.Config
import org.robolectric.util.ReflectionHelpers

/** Android ended the app and starts the playback service again, with the old media notification still there. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class EndedAppCardTest {
    private val context = ApplicationProvider.getApplicationContext<Context>()
    private val notifications = context.getSystemService(NotificationManager::class.java)
    private var service: ServiceController<PlaybackService>? = null

    @After
    fun tearDown() {
        service?.destroy()
    }

    @Test
    fun aCardLeftWithPauseOffersPlayAndNothingStarts() {
        notifications.notify(CARD_ID, card(R.drawable.media3_icon_pause))
        val service = restartService()

        val shown = notifications.activeNotifications.single()
        assertEquals(CARD_ID, shown.id)
        assertEquals("Paper Kite", shown.notification.extras.getString(Notification.EXTRA_TITLE))
        assertEquals(
            listOf(R.drawable.media3_icon_previous, R.drawable.media3_icon_play, R.drawable.media3_icon_next),
            shown.notification.actions.map { it.icon },
        )
        val play = shadowOf(shown.notification.actions[1].actionIntent)
        assertTrue(play.isForegroundService)
        assertEquals(ComponentName(context, PlaybackService::class.java), play.savedIntent.component)
        @Suppress("DEPRECATION") // The typed one came with Android 13.
        val key = play.savedIntent.getParcelableExtra<KeyEvent>(Intent.EXTRA_KEY_EVENT)
        assertEquals(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, key?.keyCode)
        assertNull(shadowOf(service).lastForegroundNotification)
        assertTrue(service.sessions.none { it.player.playWhenReady })
    }

    /** The buttons come from [SessionButtons], so a new icon there shows up here. */
    @Test
    fun likeAndShuffleGoBecauseOnlyTheRunningAppCanCarryThemOut() {
        for (isFavourite in listOf(false, true)) {
            for (shuffle in ShuffleState.entries) {
                val extras = NowPlayingExtras().apply {
                    connect {}
                    update(ExtrasFromApp(7L, isFavourite, shuffle, shuffleAfterTap = ShuffleState.OFF))
                }
                val buttons = SessionButtons.preferences(extras, 7L, Words)
                assertEquals(2, buttons.size)
                val paused = card(R.drawable.media3_icon_play, *buttons.map { it.iconResId }.toIntArray())
                assertTrue(EndedAppCard.keepWhatWorks(context, paused, tap(0)))
                assertEquals(
                    listOf(R.drawable.media3_icon_previous, R.drawable.media3_icon_play, R.drawable.media3_icon_next),
                    paused.actions.map { it.icon },
                )
            }
        }
    }

    @Test
    fun theCardOfPausedMusicLosesTheHeartWhenTheServiceStarts() {
        notifications.notify(CARD_ID, card(R.drawable.media3_icon_play, R.drawable.media3_icon_heart_unfilled))
        restartService()
        assertEquals(3, notifications.activeNotifications.single().notification.actions.size)
    }

    @Test
    fun aCardOfPausedMusicStaysAsItIs() {
        val paused = card(R.drawable.media3_icon_play)
        notifications.notify(CARD_ID, paused)
        restartService()
        assertSame(paused, shadowOf(notifications).getNotification(CARD_ID))
    }

    @Test
    fun noCardAppearsWhereThereIsNone() {
        restartService()
        assertTrue(notifications.activeNotifications.isEmpty())
    }

    @Test
    fun aNotificationWithoutButtonsIsLeftAlone() {
        val plain = Notification.Builder(context, "channel").build()
        assertFalse(EndedAppCard.keepWhatWorks(context, plain, tap(0)))
    }

    private fun restartService(): PlaybackService {
        val controller = Robolectric.buildService(PlaybackService::class.java).also { service = it }
        val playback = controller.get()
        ReflectionHelpers.setField(ContextWrapper::class.java, playback, "mBase", WithWords(playback.baseContext))
        controller.create()
        // Android has no intent for a service that it starts again by itself.
        playback.onStartCommand(null, 0, 1)
        return playback
    }

    private fun card(playPauseIcon: Int, vararg more: Int): Notification = Notification.Builder(context, "channel")
        .setSmallIcon(android.R.drawable.ic_media_play)
        .setContentTitle("Paper Kite")
        .addAction(action(R.drawable.media3_icon_previous, 1))
        .addAction(action(playPauseIcon, 2))
        .addAction(action(R.drawable.media3_icon_next, 3))
        .apply { more.forEachIndexed { index, icon -> addAction(action(icon, 4 + index)) } }
        .build()

    private fun action(icon: Int, request: Int): Notification.Action =
        Notification.Action.Builder(Icon.createWithResource(context, icon), "Button", tap(request)).build()

    private fun tap(request: Int): PendingIntent =
        PendingIntent.getService(context, request, Intent("test"), PendingIntent.FLAG_IMMUTABLE)

    private object Words : SessionButtonWords {
        override val addToFavourites = "add"
        override val removeFromFavourites = "remove"
        override val turnShuffleOn = "on"
        override val shuffleBySimilarity = "similar"
        override val turnShuffleOff = "off"
    }

    private companion object {
        const val CARD_ID = DefaultMediaNotificationProvider.DEFAULT_NOTIFICATION_ID
    }
}
