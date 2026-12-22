package dev.musicplayer.music_player.playback

import java.util.concurrent.CopyOnWriteArraySet

/** What the app asks of the sleep timer; [SleepTimer] does it. A new timer replaces the old one. */
interface SleepControls {
    val status: SleepTimerStatus

    fun startMinutes(minutes: Int)

    /** Does nothing without a song. */
    fun startEndOfSong()

    fun turnOff()
}

/**
 * Connects the Flutter bridge to the playback service's [SleepTimer]. One per process, like
 * [PlaybackFailures]: the service and the bridge run in the same process. Both run on the main
 * thread. While the service is not running, the timer is off.
 */
class SleepControlsLink : SleepControls {
    fun interface Listener {
        fun onSleepTimerChanged(status: SleepTimerStatus)
    }

    private val listeners = CopyOnWriteArraySet<Listener>()
    private var target: SleepControls? = null

    override val status: SleepTimerStatus get() = target?.status ?: SleepTimerStatus.Off

    fun link(target: SleepControls) {
        this.target = target
    }

    fun unlink(target: SleepControls) {
        if (this.target !== target) return
        this.target = null
        onChanged(status)
    }

    fun addListener(listener: Listener) {
        listeners += listener
    }

    fun removeListener(listener: Listener) {
        listeners -= listener
    }

    fun onChanged(status: SleepTimerStatus) = listeners.forEach { it.onSleepTimerChanged(status) }

    override fun startMinutes(minutes: Int) {
        target?.startMinutes(minutes)
    }

    override fun startEndOfSong() {
        target?.startEndOfSong()
    }

    override fun turnOff() {
        target?.turnOff()
    }

    companion object {
        val inThisProcess = SleepControlsLink()
    }
}
