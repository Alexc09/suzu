package dev.musicplayer.music_player.lyrics

import dev.musicplayer.music_player.system.ExportFolderPaths

/**
 * Where a song file is, split the way the Storage Access Framework names folders on phone
 * storage: the volume (`primary`, or an SD card's id such as `1A2B-3C4D`), the folder path from
 * the volume root without outer slashes (`Music/Some Folder`, empty at the root), and the file
 * name.
 */
data class SongFileLocation(val storageRoot: String, val folderPath: String, val fileName: String) {
    /** The name of a new `.lrc` file for this song. */
    val lrcFileName: String get() = baseName + LRC_ENDING

    /** Whether [candidate] is this song's `.lrc` file: the same base name, a `.lrc` ending in any case. */
    fun isLrcFileName(candidate: String): Boolean =
        candidate.length == baseName.length + LRC_ENDING.length &&
            candidate.startsWith(baseName) &&
            candidate.endsWith(LRC_ENDING, ignoreCase = true)

    /**
     * The document id of the song's folder inside a picked tree with document id
     * [treeDocumentId] (from the phone storage provider), or null when the tree does not cover
     * the folder. Folder names compare without case, as phone storage does.
     */
    fun folderDocumentIdIn(treeDocumentId: String): String? {
        val tree = ExportFolderPaths.locationOf(ExportFolderPaths.EXTERNAL_STORAGE_AUTHORITY, treeDocumentId)
        val treePath = tree.relativePath ?: return null
        if (!tree.storageRoot.equals(storageRoot, ignoreCase = true)) return null
        val isCovered = treePath.isEmpty() ||
            folderPath.equals(treePath, ignoreCase = true) ||
            folderPath.startsWith(treePath + PATH_SEPARATOR, ignoreCase = true)
        if (!isCovered) return null
        // Keep the tree's own spelling for its part, so the id matches what the provider issued.
        val belowTree = folderPath.substring(treePath.length).trimStart(PATH_SEPARATOR)
        val folder = listOf(treePath, belowTree).filter { it.isNotEmpty() }.joinToString(PATH_SEPARATOR.toString())
        return treeDocumentId.substringBefore(ROOT_SEPARATOR) + ROOT_SEPARATOR + folder
    }

    private val baseName: String get() = fileName.substringBeforeLast(EXTENSION_SEPARATOR)

    companion object {
        const val LRC_ENDING = ".lrc"

        /** Whether a file is a lyrics file, of any song. */
        fun isLrcFile(fileName: String): Boolean = fileName.endsWith(LRC_ENDING, ignoreCase = true)

        private const val PATH_SEPARATOR = '/'
        private const val ROOT_SEPARATOR = ':'
        private const val EXTENSION_SEPARATOR = '.'

        // The phone's own storage, as seen by apps (`/storage/emulated/<user>/...`), and the
        // folder every other volume (SD cards, USB drives) is mounted in (`/storage/<id>/...`).
        private val PRIMARY_STORAGE_PATH = Regex("^/storage/emulated/\\d+/(.*)$")
        private val OTHER_VOLUME_PATH = Regex("^/storage/([^/]+)/(.*)$")
        private const val EMULATED_FOLDER = "emulated"

        /** The location of an absolute song path, or null for a path outside shared storage. */
        fun fromPath(absolutePath: String): SongFileLocation? {
            PRIMARY_STORAGE_PATH.matchEntire(absolutePath)?.let { match ->
                return fromVolumePath(ExportFolderPaths.PRIMARY_STORAGE_ROOT, match.groupValues[1])
            }
            val other = OTHER_VOLUME_PATH.matchEntire(absolutePath) ?: return null
            val volume = other.groupValues[1]
            if (volume == EMULATED_FOLDER) return null
            return fromVolumePath(volume, other.groupValues[2])
        }

        private fun fromVolumePath(storageRoot: String, pathInVolume: String): SongFileLocation? {
            val fileName = pathInVolume.substringAfterLast(PATH_SEPARATOR)
            if (fileName.isEmpty()) return null
            val folderPath = pathInVolume.substringBeforeLast(PATH_SEPARATOR, missingDelimiterValue = "")
            return SongFileLocation(storageRoot, folderPath.trim(PATH_SEPARATOR), fileName)
        }
    }
}
