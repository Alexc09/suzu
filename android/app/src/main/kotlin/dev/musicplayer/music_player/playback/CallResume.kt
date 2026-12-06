package dev.musicplayer.music_player.playback

import android.media.AudioManager
import android.os.Handler
import androidx.media3.common.Player

/**
 * Settings › Playback › "Resume after a call" (on by default). Media3 handles audio focus: a call
 * takes the focus for a while, the music is held back (playback suppression), and Media3 plays
 * again when the focus comes back, which is the "on" behaviour. With the switch off, music held
 * back during a call is paused instead, so it stays paused after the call. Other short focus
 * losses (a voice assistant, another app's sound) keep Media3's resume.
 *
 * A call is told by the phone's audio mode, which needs no permission. The mode can change just
 * after the focus does, so it is checked again after [RECHECK_MS].
 */
object CallResumeRule {
    const val RECHECK_MS = 1_000L

    private val callModes = setOf(
        AudioManager.MODE_RINGTONE,
        AudioManager.MODE_IN_CALL,
        AudioManager.MODE_IN_COMMUNICATION,
        AudioManager.MODE_CALL_SCREENING,
        AudioManager.MODE_CALL_REDIRECT,
        AudioManager.MODE_COMMUNICATION_REDIRECT,
    )

    fun isCall(audioMode: Int): Boolean = audioMode in callModes

    fun shouldStayPaused(isResumeAfterCallOn: Boolean, suppressionReason: Int, audioMode: Int): Boolean =
        !isResumeAfterCallOn &&
            suppressionReason == Player.PLAYBACK_SUPPRESSION_REASON_TRANSIENT_AUDIO_FOCUS_LOSS &&
            isCall(audioMode)
}

/** Applies [CallResumeRule] to the player. Runs on the player's thread. */
class CallResumeGuard(
    private val player: Player,
    private val audioMode: () -> Int,
    private val handler: Handler,
    private val isResumeAfterCallOn: () -> Boolean,
) : Player.Listener {
    private val recheck = Runnable { pauseIfCall() }

    override fun onPlaybackSuppressionReasonChanged(playbackSuppressionReason: Int) {
        handler.removeCallbacks(recheck)
        if (playbackSuppressionReason != Player.PLAYBACK_SUPPRESSION_REASON_TRANSIENT_AUDIO_FOCUS_LOSS) return
        if (!pauseIfCall()) handler.postDelayed(recheck, CallResumeRule.RECHECK_MS)
    }

    private fun pauseIfCall(): Boolean {
        val shouldPause = player.playWhenReady &&
            CallResumeRule.shouldStayPaused(isResumeAfterCallOn(), player.playbackSuppressionReason, audioMode())
        // Silent already (held back), so no fade: the player's own pause.
        if (shouldPause) player.pause()
        return shouldPause
    }

    fun release() = handler.removeCallbacks(recheck)
}
