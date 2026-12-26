package dev.musicplayer.music_player.analysis.job

import android.content.Context
import androidx.startup.Initializer

/**
 * Runs [StaleWorkNotifications] at the start of each process, also one that Android starts only for WorkManager's
 * service. Not inside that object: the release build's lint check does not find a nested class in the manifest.
 */
class StaleWorkNotificationsAtStart : Initializer<Unit> {
    override fun create(context: Context) =
        StaleWorkNotifications.removeSoon(context, StaleWorkNotifications.WAITS_AFTER_START_MS)

    override fun dependencies(): List<Class<out Initializer<*>>> = emptyList()
}
