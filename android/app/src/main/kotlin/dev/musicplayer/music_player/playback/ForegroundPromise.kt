package dev.musicplayer.music_player.playback

import android.app.ActivityManager
import android.app.Service
import android.content.ComponentName
import android.content.pm.ServiceInfo
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.annotation.OptIn
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.DefaultMediaNotificationProvider
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.language.AppLanguage

/**
 * Android ends the app ("did not then call Service.startForeground()") when a service started with
 * startForegroundService does not come to the foreground in time. Media3 brings it there only when
 * music plays, but a start can end without music: an empty queue, no songs, a call that holds the
 * sound, a file that is gone. So a while after each start, a service that is still not in the
 * foreground goes there for a moment and leaves again.
 */
class ForegroundPromise(
    private val service: Service,
    private val isInForeground: () -> Boolean = { isInForeground(service) },
) {
    private val handler = Handler(Looper.getMainLooper())
    private val keep = Runnable(::keepNow)
    private var isOpen = false

    fun onStart() {
        isOpen = true
        handler.removeCallbacks(keep)
        handler.postDelayed(keep, WAIT_FOR_MUSIC_MS)
    }

    /** Also before the service stops itself, which Android does not forgive with a promise open. */
    fun keepNow() {
        handler.removeCallbacks(keep)
        if (isOpen && !isInForeground()) enterAndLeave()
        isOpen = false
    }

    fun onDestroy() = handler.removeCallbacks(keep)

    @OptIn(UnstableApi::class) // DefaultMediaNotificationProvider's channel
    private fun enterAndLeave() {
        val channelId = DefaultMediaNotificationProvider.DEFAULT_CHANNEL_ID
        // Media3 makes its channel with the first music notification, and there may have been none.
        NotificationManagerCompat.from(service).createNotificationChannel(
            NotificationChannelCompat.Builder(channelId, NotificationManagerCompat.IMPORTANCE_LOW)
                .setName(AppLanguage.inThisProcess(service).text(DefaultMediaNotificationProvider.DEFAULT_CHANNEL_NAME_RESOURCE_ID))
                .build(),
        )
        // Deferred: Android shows it only after 10 seconds, and it is gone by then.
        val notification = NotificationCompat.Builder(service, channelId)
            .setSmallIcon(R.drawable.ic_notification)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_DEFERRED)
            .build()
        try {
            ServiceCompat.startForeground(
                service,
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
            ServiceCompat.stopForeground(service, ServiceCompat.STOP_FOREGROUND_REMOVE)
        } catch (e: IllegalStateException) {
            // Android refuses it after a plain start from the background, which promised nothing.
            Log.i(TAG, "Not brought to the foreground: ${e.message}")
        }
    }

    companion object {
        private const val TAG = "ForegroundPromise"

        /** Android waits 5 seconds on its older versions, 10 to 30 on newer ones. */
        const val WAIT_FOR_MUSIC_MS = 3_000L

        /** Not one of the music notification's, which may be showing paused music. */
        const val NOTIFICATION_ID = 1003

        @Suppress("DEPRECATION") // getRunningServices still lists the app's own services.
        private fun isInForeground(service: Service): Boolean {
            val name = ComponentName(service, service.javaClass)
            return service.getSystemService(ActivityManager::class.java).getRunningServices(Int.MAX_VALUE)
                .any { it.service == name && it.foreground }
        }
    }
}
