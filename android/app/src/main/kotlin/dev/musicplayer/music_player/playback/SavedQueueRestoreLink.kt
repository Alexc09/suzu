package dev.musicplayer.music_player.playback

import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture

/**
 * Lets the app's own screens put back, paused, the queue that [PlaybackService] saved before Android
 * ended the app ([SavedQueueKeeper]). One per process, like [SleepControlsLink]; without a running
 * service nothing is put back.
 */
class SavedQueueRestoreLink {
    private var target: (() -> ListenableFuture<Boolean>)? = null

    /**
     * The user closed the app with a swipe in the list of recent apps, and has not opened it since: the
     * queue is forgotten when the service ends. It ends in other ways too, and the queue stays saved
     * then: after Back, or when Android stops the service of music that has been paused for a while and
     * the app's screen is gone. On the main thread.
     */
    var isSwipedAway = false

    /** On the main thread, like [unlink]. */
    fun link(target: () -> ListenableFuture<Boolean>) {
        this.target = target
    }

    fun unlink(target: () -> ListenableFuture<Boolean>) {
        if (this.target === target) this.target = null
    }

    /** True when the saved queue is in the player now, paused. On the main thread. */
    fun restorePaused(): ListenableFuture<Boolean> =
        target?.invoke() ?: Futures.immediateFuture(false)

    companion object {
        val inThisProcess = SavedQueueRestoreLink()
    }
}
