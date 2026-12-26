package dev.musicplayer.music_player.analysis.job

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.os.Build

/** The song being analysed, by which process and since when (wall clock); on disk, so it outlives the process. */
data class SongAtWork(val songId: Long, val pid: Int, val startedAtMs: Long)

/** How an earlier process of the app ended. */
enum class ProcessEnd {
    /** The app crashed, in native code or in Kotlin. */
    CRASH,

    /** Android or the user ended it (memory, swiped away, update, force stop, reboot), or Android has no record of it. */
    OTHER,

    /**
     * Maybe because of the song. Android before 11 keeps no records. Or Android's own media service crashed and
     * took the app along: some damaged files make it crash whenever they are opened.
     */
    UNKNOWN,
}

fun interface ProcessEnds {
    /** The end of process [pid], which still ran at [aliveAtMs] (wall clock). */
    fun endOf(pid: Int, aliveAtMs: Long): ProcessEnd
}

/** Asks Android, which keeps the last ends of the app's processes from Android 11 on. */
class AndroidProcessEnds(private val context: Context) : ProcessEnds {
    override fun endOf(pid: Int, aliveAtMs: Long): ProcessEnd {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return ProcessEnd.UNKNOWN
        val end = context.getSystemService(ActivityManager::class.java)
            .getHistoricalProcessExitReasons(context.packageName, pid, 1)
            // An older process can have had the same pid.
            .firstOrNull { it.timestamp >= aliveAtMs }
        return when (end?.reason) {
            ApplicationExitInfo.REASON_CRASH_NATIVE, ApplicationExitInfo.REASON_CRASH -> ProcessEnd.CRASH
            ApplicationExitInfo.REASON_DEPENDENCY_DIED -> ProcessEnd.UNKNOWN
            else -> ProcessEnd.OTHER
        }
    }
}
