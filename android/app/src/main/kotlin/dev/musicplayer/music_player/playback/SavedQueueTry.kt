package dev.musicplayer.music_player.playback

import android.os.Handler
import android.os.Looper
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.Timeline

/**
 * Follows the saved queue that was just put back until its song has opened well, and then takes the
 * store's mark away ([SavedQueueStore.beginTry]). A song that ends the whole app while it opens
 * leaves the mark behind. Opened well: [SETTLE_MS] after it was ready first, because the player
 * goes on loading then, near the song's end also the next one. Runs on the main thread.
 */
class SavedQueueTry(private val player: Player, private val store: SavedQueueStore) : Player.Listener {
    /** The restored queue is in the player, or comes next, and its song has not opened yet. */
    private var isOpening = false
    private var restoredIds: List<String>? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private val settled = Runnable(::onSettled)
    private var hasBeenReady = false
    private var isSettled = false

    /** An earlier start of the app may have left a mark. */
    private var isMarkPossible = true
    private var hasEnded = false

    /** Right before the restored queue goes into the player. Throws when it may not. */
    fun begin() {
        if (hasEnded || player.currentMediaItem != null) {
            // The mark of an earlier restore that is still opening its song stays.
            if (!isOpening) store.endTry()
            error(if (hasEnded) "The service has ended" else "Another queue started in the meantime")
        }
        mainHandler.removeCallbacks(settled)
        hasBeenReady = false
        isSettled = false
        isOpening = true
        isMarkPossible = true
        restoredIds = null
    }

    override fun onTimelineChanged(timeline: Timeline, reason: Int) {
        if (!isMarkPossible || reason != Player.TIMELINE_CHANGE_REASON_PLAYLIST_CHANGED) return
        val window = Timeline.Window()
        val ids = List(timeline.windowCount) { timeline.getWindow(it, window).mediaItem.mediaId }
        val restored = restoredIds
        when {
            !isOpening -> finish()
            restored == null -> restoredIds = ids
            // New addresses or titles keep the ids, and a song added to the queue keeps the current one.
            ids != restored && player.currentMediaItem?.mediaId !in restored -> finish()
        }
    }

    override fun onPlaybackStateChanged(playbackState: Int) {
        if (playbackState == Player.STATE_READY) onReady()
        // Restored at its very end. An empty player that is prepared is "ended" too.
        if (playbackState == Player.STATE_ENDED && player.mediaItemCount > 0) finish()
    }

    private fun onReady() {
        when {
            // Nothing was put back, or that is over: a queue of the user plays.
            !isOpening || isSettled || isAllLoaded() -> finish()
            !hasBeenReady -> {
                hasBeenReady = true
                mainHandler.postDelayed(settled, SETTLE_MS)
            }
        }
    }

    /** A seek or a short stop to load counts too: then the next time the player is ready ends the try. */
    private fun onSettled() {
        isSettled = true
        if (player.playbackState == Player.STATE_READY) finish()
    }

    override fun onIsLoadingChanged(isLoading: Boolean) {
        if (isOpening && player.playbackState == Player.STATE_READY && isAllLoaded()) finish()
    }

    /** With a song after this one, the player also stops loading for a moment before it opens that one. */
    private fun isAllLoaded() = !player.isLoading && !player.hasNextMediaItem()

    override fun onPlayerError(error: PlaybackException) = finish()

    /**
     * The service ends in the usual way. The mark of an earlier start stays when nothing was put back:
     * Android starts the service again by itself after a crash, and ends it soon after.
     */
    fun end() {
        hasEnded = true
        if (isOpening) finish()
    }

    private fun finish() {
        if (!isMarkPossible) return
        isMarkPossible = false
        isOpening = false
        mainHandler.removeCallbacks(settled)
        store.endTry()
    }

    private companion object {
        const val SETTLE_MS = 3_000L
    }
}
