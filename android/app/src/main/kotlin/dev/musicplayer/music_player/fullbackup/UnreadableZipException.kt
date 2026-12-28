package dev.musicplayer.music_player.fullbackup

import java.io.IOException

/** Why a zip, or one file in it, is not read. */
enum class ZipProblem {
    /** A pipe, as some cloud apps give: it can only be read from front to back. */
    NOT_SEEKABLE,
    NOT_A_ZIP,

    /** Cut off, or its parts contradict each other. */
    DAMAGED,

    /** Above one of the app's limits. */
    TOO_LARGE,

    /** A file unpacks to more or fewer bytes than its zip says. */
    WRONG_SIZE,
    WRONG_CHECKSUM,
}

/** The zip's own fault. An error of the storage stays a plain [IOException]. */
class UnreadableZipException(val problem: ZipProblem, message: String, cause: Throwable? = null) :
    IOException(message, cause)

internal fun damagedZip(message: String) = UnreadableZipException(ZipProblem.DAMAGED, message)
