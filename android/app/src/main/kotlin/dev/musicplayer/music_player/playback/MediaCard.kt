package dev.musicplayer.music_player.playback

import android.app.NotificationManager
import android.content.Context
import android.service.notification.StatusBarNotification
import androidx.annotation.OptIn
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.DefaultMediaNotificationProvider
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import androidx.media3.session.MediaNotification
import androidx.media3.session.PlaybackPendingIntentBuilder
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.language.AppLanguage

/**
 * The music notification, which Android shows as a media card: its id, its icon, and the card that
 * was left from before Android ended the app. Runs on the main thread.
 */
@OptIn(UnstableApi::class) // DefaultMediaNotificationProvider, PlaybackPendingIntentBuilder
class MediaCard(
    private val context: Context,
    private val session: () -> MediaLibrarySession?,
    /** Makes Media3 build the notification again. */
    private val updateNotification: () -> Unit,
) {
    private var notificationId = NOTIFICATION_IDS.first()

    /** Makes the notification show Suzu's bell, as the analysis and chords notifications do. */
    fun bellNotificationProvider(): MediaNotification.Provider =
        DefaultMediaNotificationProvider.Builder(AppLanguage.inThisProcess(context).contextFor(context))
            .setNotificationIdProvider { notificationId }.build()
            .apply { setSmallIcon(R.drawable.ic_notification) }

    /**
     * The card from before Android ended the app may still show: the music goes on in that one.
     * Null: none shows.
     */
    fun takeOverShownCard(): StatusBarNotification? {
        val card = notifications().activeNotifications.firstOrNull { it.id in NOTIFICATION_IDS }
        notificationId = card?.id ?: NOTIFICATION_IDS.first()
        return card
    }

    /** Nothing plays yet and the app is not open, so some buttons on that card are wrong ([EndedAppCard]). */
    fun correct(card: StatusBarNotification) {
        // As Media3 makes it for paused music.
        val play = PlaybackPendingIntentBuilder(context, Player.COMMAND_PLAY_PAUSE, PlaybackService::class.java)
            .setSessionId(session()?.id)
            .setStartAsForegroundService(true)
            .build()
        if (!EndedAppCard.keepWhatWorks(context, card.notification, play)) return
        notifications().notify(card.id, card.notification)
    }

    /**
     * Android hides the card of a notification it knows for good; only a new one shows again. So the
     * notification changes its id. That also works in the first minutes after a pause, while the
     * service is in the foreground and its notification can't be cancelled: Android takes the old one
     * away itself when the new one replaces it. Later, the cancel does.
     */
    fun showAgain() {
        val oldId = notificationId
        notificationId = NOTIFICATION_IDS.first { it != oldId }
        updateNotification()
        notifications().cancel(oldId)
    }

    private fun notifications() = context.getSystemService(NotificationManager::class.java)

    private companion object {
        /** The music notification has one of these at a time ([showAgain]). */
        val NOTIFICATION_IDS = listOf(DefaultMediaNotificationProvider.DEFAULT_NOTIFICATION_ID, 1002)
    }
}
