package dev.musicplayer.music_player.playback

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.os.Build

/**
 * Whether the user swiped the app out of the recent apps after [timeMs] (wall clock) and Android ended its process
 * with that. After a long pause the service has ended before, so none of the app's code hears of the swipe. False
 * before Android 11, which keeps no records.
 */
fun wasSwipedAwaySince(context: Context, timeMs: Long): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
    return context.getSystemService(ActivityManager::class.java)
        .getHistoricalProcessExitReasons(context.packageName, 0, 0)
        .any {
            it.timestamp > timeMs && it.reason == ApplicationExitInfo.REASON_USER_REQUESTED &&
                it.description.orEmpty().contains(SWIPED_AWAY)
        }
}

/** Android's own words, on newer ones after "[REMOVE TASK]"; the number that says the same is hidden from apps. */
private const val SWIPED_AWAY = "remove task"
