package dev.musicplayer.music_player.playback

import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import androidx.media3.common.C
import androidx.media3.common.ForwardingPlayer
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer

/**
 * Everything Settings › Playback changes in the player, in one place so the service only creates
 * it ([PlaybackService.startPlaybackExtras]) and releases it. Gapless playback lives in the audio
 * sink instead ([GaplessChoiceAudioSink]). Settings changes apply at once.
 */
class PlaybackExtras(
    private val player: ExoPlayer,
    private val store: PlaybackChoicesStore,
    audioManager: AudioManager,
    /** A controller (Android's media card, a car) stopped the player. */
    private val onStoppedByController: () -> Unit,
) : SleepControls {
    private val handler = Handler(Looper.getMainLooper())
    private val fader = PlaybackFader(PlayerFadeTarget(player), handler, SystemClock::elapsedRealtime, store::choices)
    private val silenceSkipper = EdgeSilenceSkipper(player, handler, SystemClock::elapsedRealtime) {
        store.choices().isSkipSilenceOn
    }
    private val callGuard = CallResumeGuard(player, { audioManager.mode }, handler) {
        store.choices().isResumeAfterCallOn
    }
    private val headphones = HeadphonesAutoPlay(audioManager, handler, { store.choices().isPlayOnHeadphonesOn }) {
        playForHeadphones()
    }

    private val fadeListener = object : Player.Listener {
        override fun onIsPlayingChanged(isPlaying: Boolean) = fader.onIsPlayingChanged(isPlaying)

        override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) = fader.onSongChanged(
            isAutoAdvance = reason == Player.MEDIA_ITEM_TRANSITION_REASON_AUTO ||
                reason == Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT,
        )

        override fun onPositionDiscontinuity(oldPosition: Player.PositionInfo, newPosition: Player.PositionInfo, reason: Int) {
            if (reason == Player.DISCONTINUITY_REASON_SEEK) fader.refresh()
        }

        override fun onRepeatModeChanged(repeatMode: Int) = fader.refresh()

        // "End of this song" of the sleep timer is done once it has paused (or the queue ended).
        override fun onPlayWhenReadyChanged(playWhenReady: Boolean, reason: Int) {
            if (reason == Player.PLAY_WHEN_READY_CHANGE_REASON_END_OF_MEDIA_ITEM) player.pauseAtEndOfMediaItems = false
        }

        override fun onPlaybackStateChanged(playbackState: Int) {
            if (playbackState == Player.STATE_ENDED) player.pauseAtEndOfMediaItems = false
        }

        override fun onTimelineChanged(timeline: androidx.media3.common.Timeline, reason: Int) = fader.refresh()
    }

    // Settings arrive from the bridge's thread; the player is used on the main thread only.
    private val choicesChanged: (PlaybackChoices) -> Unit = {
        handler.post {
            fader.refresh()
            silenceSkipper.update()
        }
    }

    /** The player the media session uses: play and pause go through the fade, and a stop is reported. */
    val sessionPlayer: Player = object : ForwardingPlayer(player) {
        override fun play() = fader.play()

        override fun pause() = fader.pause()

        override fun setPlayWhenReady(playWhenReady: Boolean) = if (playWhenReady) fader.play() else fader.pause()

        override fun stop() {
            onStoppedByController()
            super.stop()
        }
    }

    override fun fadeOutAndPause(fadeMs: Long) = fader.fadeOutAndPause(fadeMs)

    override fun setPauseAtEndOfSong(isOn: Boolean) {
        player.pauseAtEndOfMediaItems = isOn
    }

    fun start() {
        SleepControlsLink.inThisProcess.link(this)
        player.addListener(fadeListener)
        player.addListener(silenceSkipper)
        player.addListener(callGuard)
        headphones.start()
        store.addListener(choicesChanged)
        fader.refresh()
        silenceSkipper.update()
    }

    fun release() {
        SleepControlsLink.inThisProcess.unlink(this)
        player.pauseAtEndOfMediaItems = false
        store.removeListener(choicesChanged)
        headphones.stop()
        player.removeListener(fadeListener)
        player.removeListener(silenceSkipper)
        player.removeListener(callGuard)
        callGuard.release()
        silenceSkipper.release()
        fader.release()
    }

    private fun playForHeadphones() {
        val shouldPlay = HeadphonesAutoPlayRule.shouldPlay(
            isOn = store.choices().isPlayOnHeadphonesOn,
            isPlaying = player.isPlaying,
            hasSong = player.currentMediaItem != null,
            hasQueueEnded = player.playbackState == Player.STATE_ENDED,
        )
        if (!shouldPlay) return
        Log.i(TAG, "Headphones plugged in: playing (Play when headphones are plugged in is on)")
        if (player.playbackState == Player.STATE_IDLE) player.prepare()
        fader.play()
    }

    private companion object {
        const val TAG = "PlaybackExtras"
    }
}

/** [FadeTarget] on the real player. */
private class PlayerFadeTarget(private val player: ExoPlayer) : FadeTarget {
    override val isPlaying: Boolean get() = player.isPlaying
    override val playWhenReady: Boolean get() = player.playWhenReady
    override val positionMs: Long get() = player.currentPosition
    override val durationMs: Long? get() = player.duration.takeIf { it != C.TIME_UNSET && it > 0 }
    override val hasNextSong: Boolean get() = player.repeatMode == Player.REPEAT_MODE_ONE || player.hasNextMediaItem()

    override fun setVolume(volume: Float) {
        player.volume = volume
    }

    override fun play() = player.play()

    override fun pause() = player.pause()
}
