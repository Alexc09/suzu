package dev.musicplayer.music_player.analysis.job

/**
 * Whether the app is on screen, told by MainActivity. The job learns its speed apart for both
 * cases, so it also needs to know if that changed while a song ran, even there and back.
 */
class AppOnScreen {
    /** [changeCount] differs between two moments when the app came on or left the screen in between. */
    data class Moment(val isOnScreen: Boolean, val changeCount: Int)

    // Counted, because a new activity can start before the old one stops.
    private var startedActivities = 0
    private var changeCount = 0

    @Synchronized
    fun onActivityStarted() {
        if (startedActivities++ == 0) changeCount++
    }

    @Synchronized
    fun onActivityStopped() {
        if (--startedActivities == 0) changeCount++
    }

    @Synchronized
    fun now() = Moment(isOnScreen = startedActivities > 0, changeCount)

    companion object {
        /** One per process: WorkManager runs the job in the app's process. */
        val inThisProcess = AppOnScreen()
    }
}
