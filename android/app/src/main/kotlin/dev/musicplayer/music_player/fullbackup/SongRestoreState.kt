package dev.musicplayer.music_player.fullbackup

/** The newest restore of songs: how far it is, or how it ended. */
sealed interface SongRestoreState : JobState {
    /** [id] is that of [WaitingRestoreNote]. The songs are those to add, without the ones that are here already. */
    data class Running(val id: String, val songsDone: Int, val songCount: Int, override val percent: Int) : SongRestoreState, RunningJobState

    /** [addedSongs] are whole and stay, however it ended; null when the app ended first, so nobody counted. */
    data class Ended(val ending: SongRestoreEnding, val addedSongs: Int?) : SongRestoreState
}

/** Only after [SongsBack] do playlists wait. After all others the same restore can be started again. */
sealed interface SongRestoreEnding {
    /** Every song of the backup is through: here, or left out with its reason. See [WaitingRestoreNote]. */
    data object SongsBack : SongRestoreEnding

    /** [freeBytes] is null when the phone does not say it. */
    data class NoRoom(val neededBytes: Long, val freeBytes: Long?) : SongRestoreEnding

    /** The backup can't be read any more: a card taken out, or the access to the file has ended. */
    data object ZipGone : SongRestoreEnding

    /** By the user. */
    data object Stopped : SongRestoreEnding

    /** Android ended the work or the whole app. */
    data object CutOff : SongRestoreEnding

    /** [reason] is for the log, not for the user. */
    data class Failed(val reason: String) : SongRestoreEnding
}
