package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.lyrics.SongFileLocation
import dev.musicplayer.music_player.songfile.comparableFileName

/**
 * Where a song goes in the zip. [relativePath] (`Music/Pop/`, empty at the top) and [fileName] are the
 * end of [entry] and go into the list of songs with it. They can differ from [path] where that holds
 * something [ZipNameRules] refuses.
 */
data class PlannedSong(val path: String, val entry: String, val relativePath: String, val fileName: String)

/**
 * Gives every song its name in a full backup: its folders on the phone or card, below `music/`. Songs
 * that would get the same name (one on the phone and one on a card, or in other letter cases) go below
 * `music (2)/`, `music (3)/` and so on. Every name passes [names], or the song could not be restored.
 */
class FullBackupPlan(private val names: ZipNameRules) {
    /** One answer for each of [paths], in the same order. The phone's own song gets `music/`. */
    fun plan(paths: List<String>): List<PlannedSong> {
        val locations = paths.map(::locationOf)
        val taken = HashMap<String, Int>()
        val planned = arrayOfNulls<PlannedSong>(paths.size)
        // A stable sort: otherwise in the order given.
        for (index in paths.indices.sortedBy { if (locations[it].isOnPhone) 0 else 1 }) {
            val location = locations[index]
            val number = taken.merge(comparableFileName(location.relativePath + location.fileName), 1, Int::plus)!!
            planned[index] = PlannedSong(
                path = paths[index],
                entry = musicRoot(number) + ZipNameRules.SEPARATOR + location.relativePath + location.fileName,
                relativePath = location.relativePath,
                fileName = location.fileName,
            )
        }
        return planned.map { it!! }
    }

    private class Location(val isOnPhone: Boolean, val relativePath: String, val fileName: String)

    private fun locationOf(path: String): Location {
        // A path outside the phone's storage and cards keeps all its folders.
        val cleanPath = String(
            CharArray(path.length) {
                val isKept = path[it] == ZipNameRules.SEPARATOR || ZipNameRules.isSafeCharacter(path, it)
                if (isKept) path[it] else REPLACEMENT
            },
        )
        val location = SongFileLocation.fromPath(cleanPath)
        val folder = location?.folderPath ?: cleanPath.substringBeforeLast(ZipNameRules.SEPARATOR, "")
        val fileName = location?.fileName ?: cleanPath.substringAfterLast(ZipNameRules.SEPARATOR)
        val folders = folder.split(ZipNameRules.SEPARATOR).filter { it.isNotEmpty() }.map { safePart(it) }
        return Location(
            isOnPhone = path.startsWith(PHONE_STORAGE),
            // Songs in deeper folders move up; two that meet there get different numbers.
            relativePath = folders.take(names.maxParts - PARTS_BESIDE_FOLDERS).joinToString("") { it + ZipNameRules.SEPARATOR },
            fileName = safePart(fileName),
        )
    }

    /** For a [part] without unsafe characters. */
    private fun safePart(part: String): String = when {
        names.isSafePart(part) -> part
        part.isEmpty() -> REPLACEMENT.toString()
        part == "." || part == ".." -> part.replace('.', REPLACEMENT)
        else -> shorten(part)
    }

    /** Keeps the ending, which says that the file is a song. */
    private fun shorten(part: String): String {
        val ending = part.substringAfterLast('.', "").let { if (it.isEmpty()) "" else ".$it" }
            .takeIf { it.length <= LONGEST_ENDING }.orEmpty()
        var kept = part.removeSuffix(ending)
        while (kept.isNotEmpty() && !names.isSafePart(kept + ending)) {
            // Whole characters only: some take two places.
            kept = kept.substring(0, kept.offsetByCodePoints(kept.length, -1))
        }
        return kept + ending
    }

    companion object {
        /** The app's own files at the top of a full backup. [ZipDirectory] refuses a zip with two of one. */
        val APP_FILES = setOf("backup.json", "analysis.json", "embeddings.bin", "chords.json", MusicList.FILE_NAME)

        private const val MUSIC = "music"
        private val MUSIC_ROOT = Regex("$MUSIC( \\([1-9][0-9]{0,8}\\))?")

        /** Whether songs of a full backup lie below this top folder. */
        internal fun isMusicRoot(folder: String): Boolean = MUSIC_ROOT.matches(folder)

        internal fun musicRoot(number: Int): String = if (number == 1) MUSIC else "$MUSIC ($number)"

        private const val PHONE_STORAGE = "/storage/emulated/"
        private const val REPLACEMENT = '_'
        private const val LONGEST_ENDING = 16

        /** The top folder and the song itself. */
        private const val PARTS_BESIDE_FOLDERS = 2
    }
}
