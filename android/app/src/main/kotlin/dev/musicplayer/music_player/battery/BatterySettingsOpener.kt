package dev.musicplayer.music_player.battery

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.Settings

/**
 * Opens the system screen where the user can let the app run in the background.
 *
 * Not ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS: it needs the
 * REQUEST_IGNORE_BATTERY_OPTIMIZATIONS permission, which Google Play allows only for apps whose
 * core function breaks without it (a media player with a foreground service does not qualify).
 * The app's own Settings page has "Battery" / "App battery usage" on every maker, and the
 * helper's steps start there. Some builds hide or rename screens, so each intent falls back to
 * the next one.
 */
class BatterySettingsOpener(private val activity: Activity) {
    fun open() {
        val intents = listOf(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts(PACKAGE_SCHEME, activity.packageName, null)),
            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
            Intent(Settings.ACTION_SETTINGS),
        )
        for (intent in intents) {
            try {
                activity.startActivity(intent)
                return
            } catch (e: ActivityNotFoundException) {
                // This build has no such screen; try the next one.
            }
        }
        throw ActivityNotFoundException("No settings screen could be opened")
    }

    private companion object {
        const val PACKAGE_SCHEME = "package"
    }
}
