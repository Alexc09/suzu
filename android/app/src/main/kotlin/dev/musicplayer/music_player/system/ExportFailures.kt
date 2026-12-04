package dev.musicplayer.music_player.system

/** The picked folder can't be written: access was taken back, or the folder is gone. */
class ExportFolderUnavailableException(message: String, cause: Throwable? = null) :
    Exception(message, cause)

/** A file could not be written. [savedFileNames] were written before it failed. */
class ExportWriteFailedException(
    message: String,
    val savedFileNames: List<String>,
    cause: Throwable? = null,
) : Exception(message, cause)
