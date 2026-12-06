package dev.musicplayer.music_player.system

import java.io.File

/**
 * Makes the folder picker's start folder (e.g. Music/Playlists) on phone storage when it is
 * missing, because Android ignores a start folder that does not exist and opens somewhere else.
 * Called only when the user opens the picker. Best effort: where the app may not make folders
 * (some Android versions), it quietly returns false and the picker opens where Android chooses.
 */
object PickerStartFolder {
    /** True when [relativePath] under [storageRoot] is a folder now. */
    fun ensureExists(storageRoot: File, relativePath: String): Boolean {
        val trimmed = relativePath.trim('/')
        if (trimmed.isEmpty()) return storageRoot.isDirectory
        val folder = File(storageRoot, trimmed)
        return try {
            folder.isDirectory || folder.mkdirs()
        } catch (_: SecurityException) {
            false
        }
    }
}
