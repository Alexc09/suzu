package dev.musicplayer.music_player.bridge

import android.content.Context
import android.os.Build
import android.view.accessibility.AccessibilityManager

/** Android's "Time to take action" (Settings › Accessibility), which came with Android 10. */
class TimeToActBridge(private val context: Context) : TimeToActHostApi {
    override fun recommendedMs(normalMs: Long): Long {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return normalMs
        val manager = context.getSystemService(AccessibilityManager::class.java) ?: return normalMs
        return manager.getRecommendedTimeoutMillis(normalMs.toInt(), WORDS_AND_BUTTON).toLong()
    }

    private companion object {
        const val WORDS_AND_BUTTON =
            AccessibilityManager.FLAG_CONTENT_TEXT or AccessibilityManager.FLAG_CONTENT_CONTROLS
    }
}
