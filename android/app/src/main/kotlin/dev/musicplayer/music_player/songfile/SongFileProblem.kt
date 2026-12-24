package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.zip.SongZipExport
import dev.musicplayer.music_player.zip.ZipProblem
import java.io.IOException

/** Why a song file could not be saved. The names match those of the Dart side. */
enum class SongFileProblem {
    NAME_TAKEN,
    NO_SPACE,
    FOLDER_UNAVAILABLE,
    SONG_UNREADABLE,
    NOT_SUPPORTED,
    TOO_LARGE,
    WRITE_FAILED,
    ;

    companion object {
        /** A full storage and a file too large for it, told apart by the error of the system. */
        fun of(error: IOException): SongFileProblem = when (SongZipExport.problemOf(error)) {
            ZipProblem.NO_SPACE -> NO_SPACE
            ZipProblem.TOO_LARGE -> TOO_LARGE
            else -> WRITE_FAILED
        }
    }
}

class SongFileFailedException(val problem: SongFileProblem, message: String, cause: Throwable? = null) :
    Exception(message, cause)
