package dev.musicplayer.music_player.fullbackup

import dev.musicplayer.music_player.lyrics.SongFileLocation
import dev.musicplayer.music_player.songfile.comparableFileName

/** A file that is on the phone or a card now. */
data class PresentFile(val path: String, val sizeBytes: Long)

/** What a restore does with one song. */
sealed interface SongPlace {
    /** The path on this phone that stands for the song from now on. */
    val path: String

    /** The song is here already, so nothing is written. */
    data class HereAlready(override val path: String) : SongPlace

    /** Another file has the song's place and name. It stays, and the song is left out. */
    data class InTheWay(override val path: String) : SongPlace

    /**
     * The song is added to the phone's own storage, in [relativePath] (`Music/Pop/`).
     * [isDownload]: through Android's list of downloads, as its list of sound files refuses that folder.
     * [isOtherFolder]: Android doesn't let the app write to the song's own folder.
     */
    data class Add(
        override val path: String,
        val relativePath: String,
        val fileName: String,
        val isDownload: Boolean,
        val isOtherFolder: Boolean,
    ) : SongPlace
}

/**
 * Where the songs of a full backup go on this phone. A song keeps its folder when Android lets apps add
 * sound files there, and otherwise goes to the same folder below Music. Songs that were on a card go to
 * the phone's own storage. No file that is here is ever replaced.
 *
 * [present] should be every file that Android shows, not only songs. Files hidden from the app can still
 * be in the way; then Android gives the new file another name, which the writer must look at.
 */
class MusicPlacement(
    present: List<PresentFile>,
    /** The phone's own storage, such as `/storage/emulated/0`. */
    private val phoneRoot: String,
    /** From [soundFoldersOf]. */
    private val soundFolders: Set<String>,
) {
    private val byPath = present.associateBy { comparableFileName(it.path) }

    /** The same place on the phone and on each card. */
    private val byPlace = present
        .mapNotNull { file -> placeOf(file.path)?.let { it to file } }
        .groupBy({ it.first }, { it.second })

    /** One answer for each of [songs], in the same order. An earlier song can be in the way of a later one. */
    fun place(songs: List<ListedSong>): List<SongPlace> {
        val added = HashMap<String, ListedSong>()
        return songs.map { song -> placeBesideFiles(song) ?: placeBesideAdded(song, added) }
    }

    /** Null when nothing that is on the phone now speaks for or against the song. */
    private fun placeBesideFiles(song: ListedSong): SongPlace? {
        val target = targetOf(song)
        val ownPlace = song.relativePath + song.fileName
        val oldFile = byPath[comparableFileName(song.path)]
        val onPhone = byPath[comparableFileName("$phoneRoot/$ownPlace")]
        val atTarget = byPath[comparableFileName(target.path)]
        val onCards = byPlace[comparableFileName(ownPlace)].orEmpty()
        val same = (listOfNotNull(oldFile, onPhone, atTarget) + onCards).firstOrNull { it.sizeBytes == song.sizeBytes }
        // A different file on a card is no reason to leave out a song that was on the phone.
        val inTheWay = oldFile ?: onPhone ?: atTarget
        return when {
            same != null -> SongPlace.HereAlready(same.path)
            inTheWay != null -> SongPlace.InTheWay(inTheWay.path)
            else -> null
        }
    }

    /** The phone and the card can have had a song each at the same place. Both go to the phone now. */
    private fun placeBesideAdded(song: ListedSong, added: MutableMap<String, ListedSong>): SongPlace {
        val target = targetOf(song)
        val earlier = added.putIfAbsent(comparableFileName(target.path), song) ?: return target
        val isSameFile = earlier.sizeBytes == song.sizeBytes && earlier.crc32 == song.crc32
        val earlierPath = targetOf(earlier).path
        return if (isSameFile) SongPlace.HereAlready(earlierPath) else SongPlace.InTheWay(earlierPath)
    }

    private fun targetOf(song: ListedSong): SongPlace.Add {
        val topFolder = song.relativePath.substringBefore(ZipNameRules.SEPARATOR)
        // In Android's own spelling: some versions compare letter cases here.
        val allowed = (soundFolders + DOWNLOAD).find { it.equals(topFolder, ignoreCase = true) }
        val folder = if (allowed == null) {
            MUSIC + ZipNameRules.SEPARATOR + song.relativePath
        } else {
            allowed + song.relativePath.substring(topFolder.length)
        }
        return SongPlace.Add(
            path = "$phoneRoot/$folder${song.fileName}",
            relativePath = folder,
            fileName = song.fileName,
            isDownload = allowed == DOWNLOAD,
            isOtherFolder = allowed == null,
        )
    }

    companion object {
        private const val MUSIC = "Music"
        private const val DOWNLOAD = "Download"
        private const val RECORDINGS = "Recordings"
        private const val ANDROID_12 = 31

        /** The top folders where Android takes sound files of any app. Recordings came with Android 12. */
        fun soundFoldersOf(androidVersion: Int): Set<String> {
            val folders = setOf("Alarms", "Audiobooks", MUSIC, "Notifications", "Podcasts", "Ringtones")
            return if (androidVersion >= ANDROID_12) folders + RECORDINGS else folders
        }

        /** Folder and name without the storage they are on; null outside the phone's storage and cards. */
        private fun placeOf(path: String): String? {
            val location = SongFileLocation.fromPath(path) ?: return null
            val folder = if (location.folderPath.isEmpty()) "" else location.folderPath + ZipNameRules.SEPARATOR
            return comparableFileName(folder + location.fileName)
        }
    }
}
