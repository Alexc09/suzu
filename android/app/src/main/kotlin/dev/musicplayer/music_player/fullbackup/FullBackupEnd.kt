package dev.musicplayer.music_player.fullbackup

/** How a full backup ended. Only after [Saved] is there a new file in the folder. */
sealed interface FullBackupEnd {
    /** [fileName] is the name in the folder, [bytes] the size of the whole zip. Every song not among the [songCount] is in [leftOut]. */
    data class Saved(val fileName: String, val songCount: Int, val bytes: Long, val leftOut: List<LeftOutSong>) : FullBackupEnd

    /** [freeBytes] is null when the storage was full but does not say how much is free. */
    data class NoRoom(val neededBytes: Long, val freeBytes: Long?) : FullBackupEnd

    /** The card holds no file of 4 GB or more. */
    data class CardLimit(val neededBytes: Long) : FullBackupEnd

    /** The folder is gone, the app may no longer use it, or it can't rename files. */
    data object FolderGone : FullBackupEnd

    data class NoSongReadable(val leftOut: List<LeftOutSong>) : FullBackupEnd

    /** The user stopped it. [FullBackupSave] ends like this for any stop; [FullBackupJobs] knows who asked for it. */
    data object Stopped : FullBackupEnd

    /**
     * Android ended the work or the whole app before the backup was whole. [fileName] is the name it was to get; null
     * when it had none yet. Only [FullBackupJobs] gives this end.
     */
    data class CutOff(val fileName: String?) : FullBackupEnd

    /** [reason] is for the log, not for the user. */
    data class Failed(val reason: String) : FullBackupEnd
}
