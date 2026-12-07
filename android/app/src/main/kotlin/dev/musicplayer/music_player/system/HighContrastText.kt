package dev.musicplayer.music_player.system

import android.content.ContentResolver
import android.database.ContentObserver
import android.os.Handler
import android.os.Looper
import android.provider.Settings

/**
 * Android's "High contrast text" (Settings › Accessibility). Before Android 16 there is no public
 * call for it, so this reads the setting itself, which every Android version keeps.
 */
class HighContrastText(private val resolver: ContentResolver) {
    private var observer: ContentObserver? = null

    fun isOn(): Boolean = try {
        Settings.Secure.getInt(resolver, SETTING, 0) == 1
    } catch (_: SecurityException) {
        // A phone maker may keep the setting from apps.
        false
    }

    /** Calls [onChange] on the main thread until [stopListening]. */
    fun listen(onChange: (Boolean) -> Unit) {
        stopListening()
        val started = object : ContentObserver(Handler(Looper.getMainLooper())) {
            override fun onChange(selfChange: Boolean) = onChange(isOn())
        }
        try {
            resolver.registerContentObserver(Settings.Secure.getUriFor(SETTING), false, started)
            observer = started
        } catch (_: SecurityException) {
            // As in isOn: without access it stays off.
        }
    }

    fun stopListening() {
        observer?.let(resolver::unregisterContentObserver)
        observer = null
    }

    private companion object {
        const val SETTING = "high_text_contrast_enabled"
    }
}
