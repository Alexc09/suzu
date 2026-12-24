package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters
import dev.musicplayer.music_player.sound.EffectTargets

/** The sound a song is saved with: a snapshot, so what is changed in the player later does not reach the file. */
data class SongFileSound(
    val targets: EffectTargets,
    val playback: PlaybackParameters,
    /** The song's own tempo, which the delay and 8D follow; null when not known. */
    val bpm: Double?,
)
