package dev.musicplayer.music_player.playback

import androidx.annotation.OptIn
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.common.util.Util

/**
 * Whether Play/Pause shows Pause, by the rule of Media3's own notification: also while the next song
 * is still being loaded. [Player.isPlaying] is false for that moment, so a button that follows it
 * turns into Play and back at every change of song.
 */
val Player.showsPause: Boolean
    @OptIn(UnstableApi::class) // Util.shouldShowPlayButton
    get() = !Util.shouldShowPlayButton(this)
