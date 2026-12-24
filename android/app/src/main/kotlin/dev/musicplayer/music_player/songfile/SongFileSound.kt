package dev.musicplayer.music_player.songfile

import androidx.media3.common.PlaybackParameters

/** The sound a song is saved with: a snapshot, so what is changed in the player later does not reach the file. */
data class SongFileSound(val playback: PlaybackParameters)
