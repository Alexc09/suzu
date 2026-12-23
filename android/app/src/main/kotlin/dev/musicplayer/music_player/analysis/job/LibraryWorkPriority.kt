package dev.musicplayer.music_player.analysis.job

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Process

/** The thread priority of work on the whole library, which nobody waits for. */
object LibraryWorkPriority {
    /**
     * Priority 9: just above [Process.THREAD_PRIORITY_BACKGROUND] (10), the lowest that stays
     * out of the background CPU group; normal app threads run at 0.
     */
    private const val PLUGGED_IN = Process.THREAD_PRIORITY_BACKGROUND + Process.THREAD_PRIORITY_MORE_FAVORABLE

    fun now(context: Context): Int = if (isPluggedIn(context)) PLUGGED_IN else Process.THREAD_PRIORITY_BACKGROUND

    /** Plugged in to any charger (the battery may be full). */
    private fun isPluggedIn(context: Context): Boolean {
        val battery = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        return (battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) != 0
    }
}
