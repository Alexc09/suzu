package dev.musicplayer.music_player.playback

import androidx.media3.common.Player
import androidx.media3.common.Timeline

/**
 * Saves the queue when it changes and when the song, play or pause, the repeat mode or (by a seek)
 * the position changes; never while a song just plays on. Android may end the app at any time
 * without a word, and the card of paused music stays: its Play then goes on from here
 * ([QueueResumption]).
 *
 * Songs that are [isPrivate] are never saved, and with such a song playing nothing is. The saved
 * queue is forgotten when the user is done with it: the card dismissed, the app swiped away, the queue
 * emptied. With [isKeptAfterClose] only an emptied queue is, and closing saves the exact position.
 * Runs on the main thread.
 */
class SavedQueueKeeper(
    private val player: Player,
    /** A file opened from another app, or a song whose details are hidden. */
    private val isPrivate: (songId: Long) -> Boolean,
    private val save: (SavedQueue?) -> Unit,
    /** Settings › Playback › "Keep the queue". */
    private val isKeptAfterClose: () -> Boolean = { false },
) : Player.Listener {
    /** Null for a song that is not saved. Kept, so a pause does not read thousands of items. */
    private var songIds: List<Long?> = emptyList()
    private var isChanged = false
    private var isDismissed = false

    override fun onTimelineChanged(timeline: Timeline, reason: Int) {
        // The other reason is only a song's length that became known.
        if (reason != Player.TIMELINE_CHANGE_REASON_PLAYLIST_CHANGED) return
        val window = Timeline.Window()
        songIds = List(timeline.windowCount) { index ->
            val mediaId = timeline.getWindow(index, window).mediaItem.mediaId
            mediaId.toLongOrNull()?.takeUnless(isPrivate)
        }
        isChanged = true
    }

    override fun onPositionDiscontinuity(
        oldPosition: Player.PositionInfo,
        newPosition: Player.PositionInfo,
        reason: Int,
    ) {
        // Skipped silence also comes here, often.
        if (reason == Player.DISCONTINUITY_REASON_SEEK) isChanged = true
    }

    override fun onEvents(player: Player, events: Player.Events) {
        if (!isChanged && !events.containsAny(*SAVING_EVENTS)) return
        isChanged = false
        if (isDismissed && player.playbackState == Player.STATE_IDLE) return
        isDismissed = false
        save(queueNow())
    }

    /**
     * The card was dismissed; the player has not stopped yet. A forgotten queue is not saved until the
     * player loads a song again.
     */
    fun onStoppedByController() {
        if (isKeptAfterClose()) return saveNow()
        isDismissed = true
        save(null)
    }

    /**
     * The service ends in the usual way, and its card with it. The queue stays saved for the next start,
     * unless the user swiped the app away ([isSwipedAway]) and does not keep the queue. A service that never had a queue may have been
     * started again by Android, with the card of the one before still there.
     */
    fun end(isSwipedAway: Boolean) {
        if (isKeptAfterClose()) return saveNow()
        if (isSwipedAway && player.mediaItemCount > 0) save(null)
    }

    /** The phone turns off, maybe in the middle of a song. */
    fun onShutdown() {
        if (isKeptAfterClose()) saveNow()
    }

    /** Not with an empty player: a queue that has not come back yet stays saved. */
    private fun saveNow() {
        if (player.mediaItemCount == 0) return
        // A stopped player no longer says that the queue had ended. What it had was saved before it
        // stopped, except after a card dismissed before the user switched this on.
        if (player.playbackState == Player.STATE_IDLE && !isDismissed) return
        save(queueNow())
    }

    private fun queueNow(): SavedQueue? {
        val index = player.currentMediaItemIndex
        if (songIds.getOrNull(index) == null) return null
        val hasEnded = player.playbackState == Player.STATE_ENDED
        return SavedQueue(
            songIds = songIds.filterNotNull(),
            currentIndex = songIds.take(index).count { it != null },
            // From the end of the last song, Play would stop at once.
            positionMs = if (hasEnded) 0 else player.currentPosition.coerceAtLeast(0),
            repeatMode = player.repeatMode,
        )
    }

    private companion object {
        val SAVING_EVENTS = intArrayOf(
            Player.EVENT_MEDIA_ITEM_TRANSITION,
            Player.EVENT_IS_PLAYING_CHANGED,
            Player.EVENT_REPEAT_MODE_CHANGED,
        )
    }
}
