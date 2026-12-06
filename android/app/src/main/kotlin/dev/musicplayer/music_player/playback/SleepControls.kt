package dev.musicplayer.music_player.playback

/** What the sleep timer asks of the player; [PlaybackExtras] does it. */
interface SleepControls {
    /** Eases the volume down over [fadeMs], then pauses. */
    fun fadeOutAndPause(fadeMs: Long)

    /** On: pauses when the song playing now ends, then switches itself off. */
    fun setPauseAtEndOfSong(isOn: Boolean)
}

/**
 * Passes the Flutter bridge's sleep timer calls to the playback service's [PlaybackExtras]. One per
 * process, like [PlaybackFailures]: the service and the bridge run in the same process. Both run on
 * the main thread.
 */
class SleepControlsLink : SleepControls {
    private var target: SleepControls? = null

    /** False while the playback service is not running. */
    val isLinked: Boolean get() = target != null

    fun link(target: SleepControls) {
        this.target = target
    }

    fun unlink(target: SleepControls) {
        if (this.target === target) this.target = null
    }

    override fun fadeOutAndPause(fadeMs: Long) {
        target?.fadeOutAndPause(fadeMs)
    }

    override fun setPauseAtEndOfSong(isOn: Boolean) {
        target?.setPauseAtEndOfSong(isOn)
    }

    companion object {
        val inThisProcess = SleepControlsLink()
    }
}
