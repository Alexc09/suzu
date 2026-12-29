package dev.musicplayer.music_player.bridge

import dev.musicplayer.music_player.songfile.SongFileProblem
import java.io.IOException

/** The error code for a full phone, the same for every way to open a file (lib/platform/phone_full.dart). */
const val PHONE_FULL_CODE = "phone-full"

/** [PHONE_FULL_CODE] when [error] came from a full phone, else [otherwise]. */
internal fun phoneFullCodeOr(otherwise: String, error: Throwable): String {
    val isFull = generateSequence(error) { it.cause }.filterIsInstance<IOException>().any {
        // Java's own file calls give the system's words only.
        SongFileProblem.of(it) == SongFileProblem.NO_SPACE || it.message.orEmpty().contains("No space left on device")
    }
    return if (isFull) PHONE_FULL_CODE else otherwise
}
