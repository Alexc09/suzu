package dev.musicplayer.music_player.lyrics

import android.content.ContentResolver
import android.content.Context
import android.net.Uri
import android.provider.DocumentsContract
import dev.musicplayer.music_player.system.ExportFolderPaths

/**
 * The folders this app may read through the Storage Access Framework. Android keeps the grants;
 * this class also remembers which ones the user picked for lyrics, so a picked export folder
 * alone does not count as "lyrics files can be read".
 */
class LyricsFolderGrants(context: Context) {
    private val contentResolver: ContentResolver = context.contentResolver
    private val preferences = context.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    /** Every phone storage folder this app keeps read access to, lyrics folders first. */
    fun readableTrees(): List<Uri> {
        val picked = pickedForLyrics()
        return contentResolver.persistedUriPermissions
            .filter { it.isReadPermission && isPhoneStorageTree(it.uri) }
            .map { it.uri }
            .sortedByDescending { it.toString() in picked }
    }

    /** Whether a folder picked for lyrics still has its read grant. */
    fun hasLyricsFolder(): Boolean {
        val picked = pickedForLyrics()
        return readableTrees().any { it.toString() in picked }
    }

    fun rememberLyricsFolder(treeUri: Uri) {
        preferences.edit().putStringSet(PICKED_TREES_KEY, pickedForLyrics() + treeUri.toString()).apply()
    }

    private fun pickedForLyrics(): Set<String> = preferences.getStringSet(PICKED_TREES_KEY, null).orEmpty()

    private fun isPhoneStorageTree(uri: Uri): Boolean =
        uri.authority == ExportFolderPaths.EXTERNAL_STORAGE_AUTHORITY && DocumentsContract.isTreeUri(uri)

    private companion object {
        const val PREFERENCES_NAME = "lyrics_folders"
        const val PICKED_TREES_KEY = "picked_tree_uris"
    }
}
