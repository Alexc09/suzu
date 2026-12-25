package dev.musicplayer.music_player.playback

import android.os.Handler
import android.util.Log
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.analytics.AnalyticsListener
import androidx.media3.exoplayer.audio.AudioSink

/**
 * Keeps old audio outputs (Android's AudioTrack) from being used again. After a long pause the
 * output behind a paused track can be gone or asleep (seen on a phone with a wired headset): play
 * then gives no sound and the position stands still, until the headset is plugged in again.
 *
 * - Paused for [RELEASE_AFTER_MS]: the output and decoder are let go ([setAudioOff]). The player
 *   stays ready, so the queue, the position and the notification don't change.
 * - Playing again: a new output opens at the same position, also when the phone froze the app before
 *   the timer ran, and when the song was only loaded, as the queue that comes back paused.
 * - Play while the song loads: Media3 opens a new output for every start, seek and skip. That one is
 *   used, however long the loading takes; only one from before a long silence is opened again.
 * - Playing, but the position stands still for [StalledOutputRule.STALLED_AFTER_CHECKS] checks: the
 *   output is opened again ([StalledOutputRule]), before Media3 gives up on the song after 10 s.
 *
 * The player needs [newOutputs] as a listener too. Runs on the player's thread. No timer runs while the
 * output is let go, and none keeps the phone awake.
 */
class FreshAudioOutput(
    private val player: Player,
    private val handler: Handler,
    private val nowMs: () -> Long,
    /** Says where the music plays, for the log. */
    private val describeOutput: () -> String,
) : Player.Listener {
    private val stalledRule = StalledOutputRule()

    /** Since when the output has had nothing to play: it was opened, or the music stopped. Null without one. */
    private var idleSinceMs: Long? = null
    private var isLetGo = false
    private val letGo = Runnable { letGoOfOutput() }
    private val check = Runnable { checkPosition() }

    /** Hears of every audio output Media3 opens. */
    val newOutputs: AnalyticsListener = @OptIn(UnstableApi::class) object : AnalyticsListener {
        override fun onAudioTrackInitialized(eventTime: AnalyticsListener.EventTime, audioTrackConfig: AudioSink.AudioTrackConfig) {
            idleSinceMs = nowMs()
        }
    }

    /** Before the song has loaded: it would run on without sound until the output is there. */
    override fun onPlayWhenReadyChanged(playWhenReady: Boolean, reason: Int) {
        if (playWhenReady && isLetGo) openAfterLettingGo()
    }

    override fun onIsPlayingChanged(isPlaying: Boolean) {
        handler.removeCallbacks(check)
        handler.removeCallbacks(letGo)
        if (!isPlaying) {
            if (idleSinceMs != null) idleSinceMs = nowMs()
            handler.postDelayed(letGo, RELEASE_AFTER_MS)
            return
        }
        val idleMs = idleSinceMs?.let { nowMs() - it } ?: 0L
        // Let go while the music waited for a call to end.
        if (isLetGo) openAfterLettingGo() else if (idleMs >= RELEASE_AFTER_MS) openAfterFrozenPause(idleMs)
        stalledRule.onPlayingStarted()
        handler.postDelayed(check, CHECK_EVERY_MS)
    }

    fun release() {
        handler.removeCallbacks(check)
        handler.removeCallbacks(letGo)
    }

    private fun letGoOfOutput() {
        // Stopped or ended players hold no output, and loading ones open theirs soon.
        if (player.isPlaying || player.playbackState != Player.STATE_READY) return
        isLetGo = true
        idleSinceMs = null
        setAudioOff(true)
    }

    private fun openAfterLettingGo() {
        Log.i(TAG, "Playing again at ${player.currentPosition} ms with a new audio output, as the old one was let go. ${describeOutput()}")
        isLetGo = false
        setAudioOff(false)
    }

    private fun openAfterFrozenPause(idleMs: Long) {
        Log.i(
            TAG,
            "Playing again at ${player.currentPosition} ms with a new audio output: the old one had nothing to play " +
                "for ${idleMs / MS_PER_SECOND} s. ${describeOutput()}",
        )
        reopen()
    }

    private fun checkPosition() {
        if (!player.isPlaying) return
        if (stalledRule.shouldReopen(player.currentMediaItemIndex, player.currentPosition)) {
            Log.w(TAG, "No sound moves at ${player.currentPosition} ms: opening the audio output again. ${describeOutput()}")
            reopen()
        }
        handler.removeCallbacks(check)
        handler.postDelayed(check, CHECK_EVERY_MS)
    }

    /** Media3 closes the output and decoder on a stop, and keeps the queue, position and play state. */
    private fun reopen() {
        player.stop()
        player.prepare()
    }

    /** Without its audio track the player closes the output and stays ready at the same position. */
    private fun setAudioOff(isOff: Boolean) {
        player.trackSelectionParameters = player.trackSelectionParameters.buildUpon()
            .setTrackTypeDisabled(C.TRACK_TYPE_AUDIO, isOff)
            .build()
    }

    companion object {
        const val TAG = "FreshAudioOutput"

        /** A shorter pause resumes on the output it has, at once. */
        const val RELEASE_AFTER_MS = 30_000L
        const val CHECK_EVERY_MS = 1_000L
        private const val MS_PER_SECOND = 1_000L
    }
}

/**
 * Whether playing music stands still: the position has not moved for [STALLED_AFTER_CHECKS] checks in
 * a row. At most [MAX_REOPENS] tries until it moves again; then Media3's own stuck-player error
 * decides.
 */
class StalledOutputRule {
    private var lastIndex = -1
    private var lastPositionMs = -1L
    private var stillChecks = 0
    private var reopens = 0

    /** Play started, also right after a reopen: count from here, but keep the number of tries. */
    fun onPlayingStarted() {
        lastIndex = -1
        stillChecks = 0
    }

    fun shouldReopen(index: Int, positionMs: Long): Boolean {
        val isFirstCheck = lastIndex < 0
        val hasMoved = index != lastIndex || kotlin.math.abs(positionMs - lastPositionMs) >= MIN_MOVE_MS
        if (isFirstCheck || hasMoved) {
            if (!isFirstCheck) reopens = 0
            lastIndex = index
            lastPositionMs = positionMs
            stillChecks = 0
            return false
        }
        stillChecks++
        if (stillChecks < STALLED_AFTER_CHECKS || reopens >= MAX_REOPENS) return false
        reopens++
        stillChecks = 0
        return true
    }

    companion object {
        /** Checks are 1 s apart: longer than a slow Bluetooth output needs to start. */
        const val STALLED_AFTER_CHECKS = 3
        const val MAX_REOPENS = 2

        /** Far less than one second of music at the slowest speed, more than reading noise. */
        const val MIN_MOVE_MS = 50L
    }
}
