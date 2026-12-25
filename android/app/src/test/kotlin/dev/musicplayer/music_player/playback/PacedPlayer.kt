package dev.musicplayer.music_player.playback

import android.content.Context
import android.os.Looper
import androidx.media3.common.Player
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.audio.AudioSink
import java.util.concurrent.TimeUnit
import org.robolectric.Shadows.shadowOf

/**
 * A real player whose songs play as fast as the test's clock runs ([PacedAudioOutputs]). On
 * Robolectric's own output all sound counts as played as soon as it is written, also while paused: a
 * player that then finds nothing left to hear can stay in "buffering" for good, now and then.
 */
fun pacedPlayer(context: Context, outputs: PacedAudioOutputs = PacedAudioOutputs(context)): ExoPlayer {
    val renderers = object : DefaultRenderersFactory(context) {
        override fun buildAudioSink(context: Context, enableFloatOutput: Boolean, enableAudioOutputPlaybackParams: Boolean): AudioSink =
            super.buildAudioSink(context, enableFloatOutput, enableAudioOutputPlaybackParams)!!
                .apply { setAudioOutputProvider(outputs) }
    }
    return ExoPlayer.Builder(context, renderers).build()
}

/** Moves the test's clock on by [ms], and lets the main thread and the player's own do what is due. */
fun ExoPlayer.step(ms: Long) {
    // Files are read on another thread, in real time.
    if (playbackState == Player.STATE_BUFFERING) Thread.sleep(1)
    shadowOf(Looper.getMainLooper()).idleFor(ms, TimeUnit.MILLISECONDS)
    shadowOf(playbackLooper).idle()
    shadowOf(Looper.getMainLooper()).idle()
}
