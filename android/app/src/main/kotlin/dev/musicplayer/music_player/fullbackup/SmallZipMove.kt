package dev.musicplayer.music_player.fullbackup

import java.io.File
import java.io.IOException

/**
 * Moves this small backup to [place], or copies and deletes it where Android can't move it. Throws [IOException], with
 * this file still there, when it can do neither.
 */
internal fun File.moveSmallZipTo(place: File) {
    if (renameTo(place)) return
    try {
        copyTo(place)
    } catch (e: IOException) {
        place.delete()
        throw e
    }
    delete()
}
