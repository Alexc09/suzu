package dev.musicplayer.music_player.playback

import android.os.Handler
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import dev.musicplayer.music_player.sound.SkippedSilence

/**
 * Settings › Playback › "Skip silence": "Skips long quiet parts at the start and end of songs".
 * The sound chain's silence step (Media3's, with the values of [SkippedSilence]) would also shorten
 * quiet moments in the middle of a song, so it is only switched on:
 * - from the start of each song (also after a jump back to it) until the music begins: once
 *   nothing was skipped for [START_SETTLE_MS] (and the song is past [MIN_START_MS]) the start is over.
 *   Media3 reports a skip only when it is over, however long it was, so while it goes on it is seen
 *   by the position, which runs ahead of the clock ([isSkipping]);
 * - in the last [END_WINDOW_MS] of each song.
 * [SkippedSilence.KEPT_MS] of each silence stays. All times here are times in the song, as there, so
 * the rule is the same at every speed.
 */
object EdgeSilenceRule {
    /**
     * The start lasts at least this long, because the first skip of a silent start shows only once 0.5 s of it (half
     * of [SkippedSilence.KEPT_MS]) has gone to the output. After a change of song that takes longer: Media3 sets the
     * speed again then and empties the sound chain for it, so up to 1.1 s of the silence plays first and the 0.5 s
     * after it. The rest of the 2 s is for a short sound before the silence (a click).
     */
    const val MIN_START_MS = 2_000L

    /**
     * After this long without a skip the silence is over. Longer than the time between two skips in one
     * silence (a check, 0.25 s). Not longer than what is kept of a silence: then one long rest would keep the
     * start going until the next one, and a song of single notes would lose a part of all its long rests.
     */
    const val START_SETTLE_MS = SkippedSilence.KEPT_MS

    /** A jump to here or before plays the start again. */
    const val AT_START_MS = 1_000L

    /**
     * Must hold the end's whole silence, or a part of it plays. A silence is worked through in one go once this
     * is switched on, and switching on takes at most a check (0.25 s) and what the output holds (under 1 s):
     * 2.5 s of the song at speed 2. The rest is room for a long quiet end; more would take in more of the music.
     */
    const val END_WINDOW_MS = 15_000L

    /**
     * The position ran ahead by at least this: more than its own jitter, and less than the one step
     * ([SkippedSilence.STEP_MS]) that a short skip or a slow decoder gives between two checks.
     */
    const val MIN_SKIPPED_MS = 300L

    /** Whether the song is still in its quiet start: [songMsSinceLastSkip] counts from the song's start or the last skip. */
    fun isStillStarting(positionMs: Long, songMsSinceLastSkip: Float): Boolean =
        positionMs < MIN_START_MS || songMsSinceLastSkip < START_SETTLE_MS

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

    private fun isAtStart(positionMs: Long) = positionMs <= EdgeSilenceRule.AT_START_MS

    private fun startAgain() {
        isStarting = true
        lastSkipAtMs = nowMs()
    }

    override fun onIsPlayingChanged(isPlaying: Boolean) {
        // The time of a pause does not count: a skip that goes on gets its time to show again.
        if (isPlaying) lastSkipAtMs = nowMs()
        update()
    }

    /** Works out the switch again (also after the setting changed). */
    fun update() {
        handler.removeCallbacks(tick)
        val positionMs = player.currentPosition
        val now = nowMs()
        val speed = player.playbackParameters.speed
        if (EdgeSilenceRule.isSkipping(positionMs - checkedPositionMs, now - checkedAtMs, speed)) {
            lastSkipAtMs = now
        }
        checkedAtMs = now
        checkedPositionMs = positionMs
        if (isStarting) isStarting = EdgeSilenceRule.isStillStarting(positionMs, (now - lastSkipAtMs) * speed)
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
