package dev.musicplayer.music_player.playback

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import androidx.core.content.ContextCompat

/** Hears, on the main thread, that the phone turns off or restarts. Android ends the apps without a word after that. */
class ShutdownListener(private val context: Context, private val onShutdown: () -> Unit) : BroadcastReceiver() {
    fun start() {
        ContextCompat.registerReceiver(
            context,
            this,
            IntentFilter(Intent.ACTION_SHUTDOWN),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
    }

    fun stop() = context.unregisterReceiver(this)

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_SHUTDOWN) onShutdown()
    }
}
