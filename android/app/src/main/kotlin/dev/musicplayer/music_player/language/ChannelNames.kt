package dev.musicplayer.music_player.language

import android.app.NotificationManager
import android.content.Context
import android.os.Build
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.DefaultMediaNotificationProvider
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.analysis.job.WorkNotification

/**
 * The names of the notification channels, which Android's settings show. Android keeps the name a channel was made
 * with, and neither Media3 nor WorkNotification touches a channel that exists.
 */
object ChannelNames {
    @OptIn(UnstableApi::class) // DefaultMediaNotificationProvider's channel
    private val nameIds = mapOf(
        WorkNotification.CHANNEL_ID to R.string.analysis_notification_channel,
        DefaultMediaNotificationProvider.DEFAULT_CHANNEL_ID to DefaultMediaNotificationProvider.DEFAULT_CHANNEL_NAME_RESOURCE_ID,
    )

    /** Renames the channels that exist. What the user set for them stays. */
    fun show(context: Context, words: AppWords) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        for ((id, nameId) in nameIds) {
            val channel = manager.getNotificationChannel(id) ?: continue
            val name = words.text(nameId)
            if (channel.name?.toString() == name) continue
            channel.name = name
            manager.createNotificationChannel(channel)
        }
    }
}
