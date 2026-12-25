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
 * Everything Settings › Playback changes in the player, and the [SleepTimer], in one place so the
 * service only creates it ([PlaybackService.startPlaybackExtras]) and releases it. Gapless playback
 * lives in the audio sink instead ([GaplessChoiceAudioSink]). Settings changes apply at once.
 */
class PlaybackExtras(
    private val player: ExoPlayer,
    private val store: PlaybackChoicesStore,
    audioManager: AudioManager,
    /** Puts a controller's songs in the places from the first to before the second number. */
    private val replaceSongs: (from: Int, to: Int, songs: List<MediaItem>) -> Unit = player::replaceMediaItems,
    /** A controller (Android's media card, a car) stopped the player. */
    private val onStoppedByController: () -> Unit,
) {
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

    private val sleepTimer = SleepTimer(
        player,
        fader,
        handler,
        SystemClock::elapsedRealtime,
        setPauseAtEndOfSong = { player.pauseAtEndOfMediaItems = it },
        onChanged = SleepControlsLink.inThisProcess::onChanged,
    )

    private val fadeListener = object : Player.Listener {
        override fun onIsPlayingChanged(isPlaying: Boolean) = fader.onIsPlayingChanged(isPlaying)

        override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) = fader.onSongChanged(
            isAutoAdvance = reason == Player.MEDIA_ITEM_TRANSITION_REASON_AUTO ||
                reason == Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT,
        )

        override fun onPositionDiscontinuity(oldPosition: Player.PositionInfo, newPosition: Player.PositionInfo, reason: Int) {
            if (reason != Player.DISCONTINUITY_REASON_SEEK) return
            // "Skip silence" jumps too, but only forwards.
            val isBack = newPosition.mediaItemIndex == oldPosition.mediaItemIndex && newPosition.positionMs < oldPosition.positionMs
            if (isBack) fader.onJumpedBack() else fader.refresh()
        }

        override fun onRepeatModeChanged(repeatMode: Int) = fader.refresh()

        override fun onTimelineChanged(timeline: androidx.media3.common.Timeline, reason: Int) = fader.refresh()
    }

    // Settings arrive from the bridge's thread; the player is used on the main thread only.
    private val choicesChanged: (PlaybackChoices) -> Unit = {
        handler.post {
            fader.refresh()
            silenceSkipper.update()
        }
    }

    /**
     * The player the media session uses: play and pause go through the fade, a stop is
     * reported, and new facts of the playing song leave it playing.
     */
    val sessionPlayer: Player = object : ForwardingPlayer(player) {
        override fun play() = fader.play()

        override fun pause() = fader.pause()

        override fun setPlayWhenReady(playWhenReady: Boolean) = if (playWhenReady) fader.play() else fader.pause()

        override fun replaceMediaItem(index: Int, mediaItem: MediaItem) = replaceSongs(index, index + 1, listOf(mediaItem))

        override fun replaceMediaItems(fromIndex: Int, toIndex: Int, mediaItems: List<MediaItem>) =
            replaceSongs(fromIndex, toIndex, mediaItems)

        override fun stop() {
            onStoppedByController()
            super.stop()
        }
    }

    fun start() {
        SleepControlsLink.inThisProcess.link(sleepTimer)
        player.addListener(fadeListener)
        player.addListener(sleepTimer)
        player.addListener(silenceSkipper)
        player.addListener(callGuard)
        headphones.start()
        store.addListener(choicesChanged)
        fader.refresh()
        silenceSkipper.update()
    }

    fun release() {
        sleepTimer.turnOff()
        SleepControlsLink.inThisProcess.unlink(sleepTimer)
        player.removeListener(sleepTimer)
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
