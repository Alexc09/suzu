package dev.musicplayer.music_player.system

import android.system.ErrnoException
import android.system.Os
import java.io.File
import java.io.IOException

/**
 * Makes this folder of the app, unless it is there. Throws an [IOException] with the system's own reason: File.mkdirs
 * hides it, and the next file then fails with "no such file", also when the phone is full.
 */
fun File.makeOwnFolder(makeOne: (path: String) -> Unit = { Os.mkdir(it, OWNER_ONLY) }) {
    if (mkdirs() || isDirectory) return
    val firstMissing = generateSequence(this) { it.parentFile }.takeWhile { !it.exists() }.lastOrNull()
        ?: throw IOException("$name is no folder")
    try {
        makeOne(firstMissing.path)
    } catch (e: ErrnoException) {
        throw IOException("Can't make the folder ${firstMissing.name}: ${e.message}", e)
    }
    // There was room at the second try.
    if (!mkdirs() && !isDirectory) throw IOException("Can't make the folder $name")
}

/** rwx------, in the octal numbers that Kotlin has no sign for. */
private const val OWNER_ONLY = 7 * 8 * 8
