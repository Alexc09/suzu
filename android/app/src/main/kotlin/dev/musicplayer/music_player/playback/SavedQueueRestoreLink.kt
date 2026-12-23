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
     * The app's screen was closed with Back. A service that only ran for the screen ends with it, but
     * the user did not close the app as with a swipe: its queue stays saved. On the main thread.
     */
    var isLeftWithBack = false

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
