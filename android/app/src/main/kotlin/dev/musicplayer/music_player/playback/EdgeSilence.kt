package dev.musicplayer.music_player.playback

import android.os.Handler
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer

/**
 * Settings › Playback › "Skip silence": "Skips long quiet parts at the start and end of songs".
 * Media3's own silence skipping (SilenceSkippingAudioProcessor, already in the sound chain) would
 * also shorten quiet moments in the middle of a song, so it is only switched on:
 * - from the start of each song (also after a jump back to it) until the music begins: once
 *   nothing was skipped for [START_SETTLE_MS] (and the song has played that long) the start is over.
 *   Media3 reports a skip only when it is over, however long it was, so while it goes on it is seen
 *   by the position, which runs ahead of the clock ([isSkipping]);
 * - in the last [END_WINDOW_MS] of each song.
 * Media3 does not drop the silence completely: it keeps a short part of it (at most 2 s).
 */
object EdgeSilenceRule {
    const val START_SETTLE_MS = 1_000L
    const val END_WINDOW_MS = 15_000L

    /** As much skipped silence as Media3 reports, so the short gaps between notes don't count. */
    const val MIN_SKIPPED_MS = 300L

    /** Whether the song is still in its quiet start: [msSinceLastSkip] counts from the song's start or the last skip. */
    fun isStillStarting(positionMs: Long, msSinceLastSkip: Long): Boolean =
        positionMs < START_SETTLE_MS || msSinceLastSkip < START_SETTLE_MS

    /** Whether silence was skipped while the song went on by [movedMs] in [elapsedMs] at this [speed]. */
    fun isSkipping(movedMs: Long, elapsedMs: Long, speed: Float): Boolean = movedMs - elapsedMs * speed >= MIN_SKIPPED_MS

    fun shouldSkip(isOn: Boolean, isStarting: Boolean, positionMs: Long, durationMs: Long?): Boolean {
        if (!isOn) return false
        if (isStarting) return true
        return durationMs != null && durationMs > 0 && durationMs - positionMs <= END_WINDOW_MS
    }
}

/** Switches Media3's silence skipping on and off along [EdgeSilenceRule]. Runs on the player's thread. */
class EdgeSilenceSkipper(
    private val player: ExoPlayer,
    private val handler: Handler,
    private val nowMs: () -> Long,
    private val isOn: () -> Boolean,
) : Player.Listener {
    private var isStarting = true
    private var lastSkipAtMs = nowMs()
    private var checkedAtMs = lastSkipAtMs
    private var checkedPositionMs = 0L
    private val tick = Runnable { update() }

    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
        val hasPlayedOn = reason == Player.MEDIA_ITEM_TRANSITION_REASON_AUTO || reason == Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT
        // A saved queue, or a song picked at a place of its own, can begin in the middle of a song.
        if (hasPlayedOn || isAtStart(player.currentPosition)) startAgain() else isStarting = false
        update()
    }

    override fun onPositionDiscontinuity(oldPosition: Player.PositionInfo, newPosition: Player.PositionInfo, reason: Int) {
        if (reason == Player.DISCONTINUITY_REASON_SILENCE_SKIP) lastSkipAtMs = nowMs()
        if (reason == Player.DISCONTINUITY_REASON_SEEK) {
            // Previous or a drag to 0:00 plays the start again; a jump into the song does not.
            if (isAtStart(newPosition.positionMs)) startAgain() else isStarting = false
        }
        update()
    }

    private fun isAtStart(positionMs: Long) = positionMs <= EdgeSilenceRule.START_SETTLE_MS

    private fun startAgain() {
        isStarting = true
        lastSkipAtMs = nowMs()
    }

    override fun onIsPlayingChanged(isPlaying: Boolean) {
        if (isPlaying) lastSkipAtMs = maxOf(lastSkipAtMs, nowMs() - EdgeSilenceRule.START_SETTLE_MS / 2)
        update()
    }

    /** Works out the switch again (also after the setting changed). */
    fun update() {
        handler.removeCallbacks(tick)
        val positionMs = player.currentPosition
        val now = nowMs()
        if (EdgeSilenceRule.isSkipping(positionMs - checkedPositionMs, now - checkedAtMs, player.playbackParameters.speed)) {
            lastSkipAtMs = now
        }
        checkedAtMs = now
        checkedPositionMs = positionMs
        if (isStarting) isStarting = EdgeSilenceRule.isStillStarting(positionMs, now - lastSkipAtMs)
        val durationMs = player.duration.takeIf { it > 0 }
        val shouldSkip = EdgeSilenceRule.shouldSkip(isOn(), isStarting, positionMs, durationMs)
        if (player.skipSilenceEnabled != shouldSkip) player.skipSilenceEnabled = shouldSkip
        if (isOn() && player.isPlaying) handler.postDelayed(tick, CHECK_MS)
    }

    fun release() {
        handler.removeCallbacks(tick)
        if (player.skipSilenceEnabled) player.skipSilenceEnabled = false
    }

    private companion object {
        const val CHECK_MS = 250L
    }
}
