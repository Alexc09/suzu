package dev.musicplayer.music_player.library

import android.net.Uri
import android.provider.DocumentsContract
import dev.musicplayer.music_player.system.ExportFolderPaths

/**
 * Turns a folder picked with Android's folder picker into a "place to look for music": the folder
 * as MediaStore writes it in RELATIVE_PATH (from the volume root, with a trailing slash), e.g. the
 * tree `primary:Podcasts` becomes `Podcasts/`. The app reads songs through MediaStore, so this
 * prefix is all it needs; no lasting access to the folder is kept.
 */
object MusicPlacePath {
    /**
     * The relative path of [treeUri], or null when it is not a folder on phone storage or an SD
     * card (a cloud drive has no path) or is a whole volume (nothing would be left out).
     */
    fun relativePathOf(treeUri: Uri): String? {
        val location = ExportFolderPaths.locationOf(treeUri.authority, DocumentsContract.getTreeDocumentId(treeUri))
        val path = location.relativePath?.takeIf { it.isNotEmpty() } ?: return null
        return "$path/"
    }
}
