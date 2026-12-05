package dev.musicplayer.music_player.battery

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import android.os.PowerManager
import android.util.Log
import dev.musicplayer.music_player.bridge.BatteryUse

/** Reads this app's battery state from Android, now (it changes while the app is away). */
class BatteryUseReader(private val context: Context) {
    fun read(): BatteryUse =
        BatteryUseRule.batteryUseOf(
            isBackgroundRestricted = isBackgroundRestricted(),
            isIgnoringOptimisations = isIgnoringOptimisations(),
        )

    private fun isBackgroundRestricted(): Boolean? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return null
        return askAndroid { context.getSystemService(ActivityManager::class.java)?.isBackgroundRestricted }
    }

    private fun isIgnoringOptimisations(): Boolean? = askAndroid {
        context.getSystemService(PowerManager::class.java)?.isIgnoringBatteryOptimizations(context.packageName)
    }

    /** Some makers' builds throw from these calls; the screen then says the app could not check. */
    private fun askAndroid(call: () -> Boolean?): Boolean? =
        try {
            call()
        } catch (e: RuntimeException) {
            Log.w(TAG, "Could not read the battery state", e)
            null
        }

    private companion object {
        const val TAG = "BatteryUseReader"
    }
}
