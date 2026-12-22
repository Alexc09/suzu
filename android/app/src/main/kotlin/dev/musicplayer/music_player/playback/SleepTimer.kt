package dev.musicplayer.music_player.playback

import android.os.Handler
import androidx.media3.common.MediaItem
import androidx.media3.common.Player

/** What the sleep timer does now. */
sealed interface SleepTimerStatus {
    data object Off : SleepTimerStatus

    /** The music stops in [remainingMs]; [minutes] is the choice it started with. */
    data class AfterMinutes(val minutes: Int, val remainingMs: Long) : SleepTimerStatus

    /** The music stops when the song playing now ends. */
    data object EndOfSong : SleepTimerStatus
}

/**
 * The sleep timer. It runs here, with the player, so the music also stops after the app was closed;
 * the app only shows it ([SleepControlsLink]). After the minutes the music fades out and pauses.
 * At the end of a song the player's own pause is exact, so nothing of the next song is heard; when
 * the song is skipped, the music pauses at once. Runs on the player's thread.
 *
 * The time is the phone's time since its start, which goes on while the phone sleeps. The handler
 * stands still then, but the phone does not sleep while music plays (the player's wake lock), and
 * each start of the sound sets the handler again. Nothing is saved: the timer ends with the service.
 */
class SleepTimer(
    private val player: Player,
    private val fader: PlaybackFader,
    private val handler: Handler,
    private val nowMs: () -> Long,
    /** ExoPlayer's pauseAtEndOfMediaItems. */
    private val setPauseAtEndOfSong: (Boolean) -> Unit,
    private val onChanged: (SleepTimerStatus) -> Unit,
) : SleepControls, Player.Listener {
    private data class Countdown(val minutes: Int, val endsAtMs: Long)

    private var countdown: Countdown? = null

    /** The media id of the song whose end is waited for. */
    private var lastSongId: String? = null
    private val timeOver = Runnable { onTimeOver() }

    override val status: SleepTimerStatus
        get() {
            if (isMissed()) clear()
            val current = countdown
            return when {
                current != null ->
                    SleepTimerStatus.AfterMinutes(current.minutes, (current.endsAtMs - nowMs()).coerceAtLeast(0))
                lastSongId != null -> SleepTimerStatus.EndOfSong
                else -> SleepTimerStatus.Off
            }
        }

    override fun startMinutes(minutes: Int) {
        require(minutes > 0) { "minutes must be positive, not $minutes" }
        clear()
        fader.stopSleepFade()
        countdown = Countdown(minutes, nowMs() + minutes * MS_PER_MINUTE)
        schedule()
        onChanged(status)
    }

    override fun startEndOfSong() {
        val songId = player.currentMediaItem?.mediaId ?: return
        clear()
        fader.stopSleepFade()
        lastSongId = songId
        setPauseAtEndOfSong(true)
        onChanged(status)
    }

    override fun turnOff() {
        clear()
        fader.stopSleepFade()
        onChanged(status)
    }

    override fun onIsPlayingChanged(isPlaying: Boolean) {
        if (!isPlaying || countdown == null) return
        if (isMissed()) end() else schedule()
    }

    override fun onPlayWhenReadyChanged(playWhenReady: Boolean, reason: Int) {
        if (reason == Player.PLAY_WHEN_READY_CHANGE_REASON_END_OF_MEDIA_ITEM) onLastSongOver()
    }

    override fun onPlaybackStateChanged(playbackState: Int) {
        if (playbackState == Player.STATE_ENDED) onLastSongOver()
    }

    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
        if (lastSongId == null || mediaItem?.mediaId == lastSongId) return
        end()
        fader.pause()
    }

    private fun onLastSongOver() {
        if (lastSongId != null) end()
    }

    private fun onTimeOver() {
        if (countdown == null) return
        end()
        fader.fadeOutAndPause(FADE_MS)
    }

    /**
     * The time was over while the phone slept with the music paused. Nothing was left to stop, and
     * music that the user starts later must play on.
     */
    private fun isMissed(): Boolean = countdown?.let { nowMs() - it.endsAtMs > MISSED_AFTER_MS } == true

    private fun schedule() {
        val endsAtMs = countdown?.endsAtMs ?: return
        handler.removeCallbacks(timeOver)
        handler.postDelayed(timeOver, (endsAtMs - nowMs()).coerceAtLeast(0))
    }

    private fun end() {
        clear()
        onChanged(status)
    }

    private fun clear() {
        handler.removeCallbacks(timeOver)
        countdown = null
        if (lastSongId != null) setPauseAtEndOfSong(false)
        lastSongId = null
    }

    companion object {
        const val FADE_MS = 5_000L

        /** More than a busy phone is ever late by. */
        const val MISSED_AFTER_MS = 10_000L
        private const val MS_PER_MINUTE = 60_000L
    }
}
