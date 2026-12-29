package dev.musicplayer.music_player.fullbackup

import android.net.Uri

/** The newest full backup: how far it is, or how it ended. */
sealed interface FullBackupState : JobState {
    /** The picked folder; null when only the name of a cut-off backup is known. */
    val treeUri: Uri?

    /** Also while it waits for its worker. [percent] is 0..100. [isWriting]: the zip has been begun in the folder. */
    data class Running(
        override val treeUri: Uri,
        val songsDone: Int,
        val songCount: Int,
        override val percent: Int,
        val isWriting: Boolean,
    ) : FullBackupState, RunningJobState

    data class Ended(override val treeUri: Uri?, val end: FullBackupEnd) : FullBackupState
}
