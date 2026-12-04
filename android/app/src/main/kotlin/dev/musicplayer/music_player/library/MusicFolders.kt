package dev.musicplayer.music_player.library

import dev.musicplayer.music_player.bridge.MusicFolder

/** Where one audio file sits: its absolute path and its folder from the storage root. */
data class AudioFileLocation(val filePath: String, val relativeFolder: String)

/** Pure folder rules shared by the folder list and the song scan. */
object MusicFolders {
    private const val SEPARATOR = '/'

    fun parentFolder(filePath: String): String = filePath.substringBeforeLast(SEPARATOR)

    /**
     * True when the file is directly in one of the picked folders or in one of their
     * subfolders. "Music/K-Pop" does not match "Music/K-Pop Remixes".
     */
    fun isInPickedFolders(filePath: String, pickedFolderPaths: Collection<String>): Boolean {
        val parent = parentFolder(filePath)
        return pickedFolderPaths.any { picked ->
            val folder = picked.trimEnd(SEPARATOR)
            parent == folder || parent.startsWith(folder + SEPARATOR)
        }
    }

    /** One entry per folder that directly holds audio, sorted by path. */
    fun group(locations: List<AudioFileLocation>): List<MusicFolder> =
        locations
            .groupBy { parentFolder(it.filePath) }
            .map { (folderPath, files) ->
                MusicFolder(
                    path = folderPath,
                    relativePath = files.first().relativeFolder,
                    songCount = files.size.toLong(),
                )
            }
            .sortedBy { it.path }
}
