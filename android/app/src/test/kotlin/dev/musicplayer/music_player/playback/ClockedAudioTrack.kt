package dev.musicplayer.music_player.playback

import android.media.AudioTrack
import android.os.SystemClock
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements
import org.robolectric.annotation.RealObject
import org.robolectric.shadows.ShadowAudioTrack

/**
 * Android's audio output that plays as fast as the test's clock runs, for tests that build the whole playback service
 * (others give their player [PacedAudioOutputs]). Robolectric's own counts sound as played once written: when a step of
 * loading (1 MB, a minute of a small file) is written at once, the player waits for more, while it has more loaded than
 * it wants, and never plays again.
 */
@Implements(AudioTrack::class)
class ClockedAudioTrack : ShadowAudioTrack() {
    @RealObject
    private lateinit var track: AudioTrack
    private var playedFrames = 0.0
    private var lookedAtMs = 0L

    @Implementation
    public override fun play() {
        lookedAtMs = SystemClock.elapsedRealtime()
        super.play()
    }

    @Implementation
    public override fun flush() {
        playedFrames = 0.0
        super.flush()
    }

    @Implementation
    public override fun getPlaybackHeadPosition(): Int {
        val now = SystemClock.elapsedRealtime()
        if (track.playState == AudioTrack.PLAYSTATE_PLAYING) playedFrames += (now - lookedAtMs) * track.sampleRate / 1000.0
        lookedAtMs = now
        playedFrames = playedFrames.coerceAtMost(super.getPlaybackHeadPosition().toDouble())
        return playedFrames.toInt()
    }
}
