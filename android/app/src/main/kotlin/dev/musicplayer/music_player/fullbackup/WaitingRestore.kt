package dev.musicplayer.music_player.fullbackup

import java.io.File

/**
 * A backup whose songs are back on the phone and whose playlists, tags and settings are not yet. [smallZip] has them.
 * [added], [hereAlready] and [leftOut] are all songs of the backup together; [pieceCount] is that of
 * [WaitingRestoreNote.songs].
 */
data class WaitingRestore(
    val id: String,
    val smallZip: File,
    val pieceCount: Int,
    val added: Int,
    val hereAlready: Int,
    val leftOut: Int,
)

/** What became of the song that was at [path] on the phone that made the backup. */
data class PlacedSong(val path: String, val outcome: SongOutcome)
