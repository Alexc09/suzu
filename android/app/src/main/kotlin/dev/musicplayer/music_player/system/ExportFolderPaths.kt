package dev.musicplayer.music_player.system

/**
 * Pure text rules for Storage Access Framework folder ids on phone storage. The external storage
 * provider names a folder "<volume>:<path from the volume root>", e.g. "primary:Music/Exports".
 * Other providers (Downloads, cloud drives) use ids with no path in them.
 */
object ExportFolderPaths {
    /** The documents provider for phone storage and SD cards. */
    const val EXTERNAL_STORAGE_AUTHORITY = "com.android.externalstorage.documents"

    /** The volume name of the phone's own storage. */
    const val PRIMARY_STORAGE_ROOT = "primary"

    private const val ROOT_SEPARATOR = ':'

    data class Location(val storageRoot: String?, val relativePath: String?)

    /** The document id of [relativePath] on phone storage, for the picker's start folder. */
    fun initialDocumentId(relativePath: String): String =
        PRIMARY_STORAGE_ROOT + ROOT_SEPARATOR + relativePath.trim('/')

    /**
     * Where a picked tree is: its volume and path, or nulls for providers whose ids hold no path.
     * The path has no slashes at either end; the volume root itself has an empty path.
     */
    fun locationOf(authority: String?, treeDocumentId: String): Location {
        val separator = treeDocumentId.indexOf(ROOT_SEPARATOR)
        if (authority != EXTERNAL_STORAGE_AUTHORITY || separator <= 0) return Location(null, null)
        return Location(
            storageRoot = treeDocumentId.substring(0, separator),
            relativePath = treeDocumentId.substring(separator + 1).trim('/'),
        )
    }

    /**
     * A name for the folder when the provider gives none: its last folder name, else the volume,
     * else the raw id.
     */
    fun fallbackLabel(location: Location, treeDocumentId: String): String =
        location.relativePath?.substringAfterLast('/')?.takeIf { it.isNotEmpty() }
            ?: location.storageRoot
            ?: treeDocumentId
}
