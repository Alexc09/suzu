package dev.musicplayer.music_player.lyrics

/**
 * The lyrics files of folders. [isKept]: each folder is listed only once, for one job that goes through all songs. To list a
 * folder with thousands of songs again for each of them takes minutes. Not kept, new files are seen at once.
 */
class LrcFolders<T>(private val isKept: Boolean) {
    private val byFolder = HashMap<String, List<T>>()

    /** [list] gives the lyrics files of [folder]. When it throws, nothing is kept. */
    fun of(folder: String, list: () -> List<T>): List<T> = if (isKept) byFolder.getOrPut(folder, list) else list()
}
