package dev.musicplayer.music_player.trim

import android.content.Context
import android.net.Uri
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import dev.musicplayer.music_player.songfile.SafeExtractors

/**
 * The trim page's own small player: plays part of a song (from the start handle, from a tapped
 * place, or the last seconds before the end handle) apart from the app's queue and playback service. Flutter pauses
 * the main player first, so this one does not take audio focus. Main thread only.
 */
class TrimPreview(private val context: Context, private val listener: Listener) {
    interface Listener {
        /** Sound started or paused at [positionMs] of the whole song. */
        fun onPlaying(isPlaying: Boolean, positionMs: Long)

        /** The part was played to its end, or it can't be played. */
        fun onEnded()
    }

    private var player: ExoPlayer? = null
    private var clipStartMs = 0L

    fun start(uri: Uri, fromMs: Long, toMs: Long) {
        val clipping = MediaItem.ClippingConfiguration.Builder().setStartPositionMs(fromMs).setEndPositionMs(toMs).build()
        clipStartMs = fromMs
        val preview = player ?: create().also { player = it }
        preview.setMediaItem(MediaItem.Builder().setUri(uri).setClippingConfiguration(clipping).build())
        preview.prepare()
        preview.play()
    }

    fun stop() {
        player?.stop()
    }

    fun release() {
        player?.release()
        player = null
    }

    private fun create(): ExoPlayer {
        val attributes = AudioAttributes.Builder().setUsage(C.USAGE_MEDIA).setContentType(C.AUDIO_CONTENT_TYPE_MUSIC).build()
        val songs = DefaultMediaSourceFactory(context, SafeExtractors())
        return ExoPlayer.Builder(context, songs).setAudioAttributes(attributes, /* handleAudioFocus= */ false).build().apply {
            addListener(object : Player.Listener {
                override fun onPlaybackStateChanged(playbackState: Int) {
                    if (playbackState == Player.STATE_ENDED) {
                        stop()
                        listener.onEnded()
                    }
                }

                // The player counts from the start of the clip.
                override fun onIsPlayingChanged(isPlaying: Boolean) =
                    listener.onPlaying(isPlaying, clipStartMs + currentPosition)

                override fun onPlayerError(error: PlaybackException) {
                    stop()
                    listener.onEnded()
                }
            })
        }
    }
}
