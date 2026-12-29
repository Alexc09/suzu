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

    /**
     * The same file, byte for byte, goes to the same place for the song at [first] in the list, so it is written once.
     * When that one fails, this one can be written to [add] in its stead.
     */
    data class Twin(val first: Int, val add: Add) : SongPlace {
        override val path: String get() = add.path
    }
}

/**
 * Where the songs of a full backup go on this phone. A song keeps its folder when Android lets apps add
 * sound files there, and otherwise goes to the same folder below Music. Songs that were on a card go to
 * the phone's own storage. No file that is here is ever replaced.
 *
 * Two different songs for one place both come back: the second gets a number, "Song (2).mp3". Which one gets it, and
 * which number, depends on the backup alone. So a second restore finds what the first one wrote, however far it came.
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
    /** The name that a new song really gets: [SongContent.nameOnPhone]. Known before, a later restore finds the file. */
    private val nameOnPhone: (String) -> String,
) {
    private val byPath = present.associateBy { comparableFileName(it.path) }

    /** The same place on the phone and on each card. */
    private val byPlace = present
        .mapNotNull { file -> placeOf(file.path)?.let { it to file } }
        .groupBy({ it.first }, { it.second })

    /** One answer for each of [songs], in the same order. */
    fun place(songs: List<ListedSong>): List<SongPlace> {
        val homes = Homes(songs, songs.map(::targetOf))
        val places = arrayOfNulls<SongPlace>(songs.size)
        val added = HashSet<String>()
        for (index in homes.order) {
            val first = homes.twinOf(index)
            places[index] = placeBesideFiles(index, homes) ?: when (val firstPlace = first?.let { places[it] }) {
                null -> freePlace(index, homes, added)
                is SongPlace.Add -> SongPlace.Twin(first, firstPlace)
                else -> firstPlace
            }
        }
        return places.map { it!! }
    }

    /** For each of [paths] the file that is there now, unless it is one of [songs], as an earlier restore put it there. */
    fun filesAt(paths: List<String>, songs: List<ListedSong>): List<String?> {
        if (paths.isEmpty()) return emptyList()
        val homes = Homes(songs, songs.map(::targetOf))
        return paths.map { path -> byPath[comparableFileName(path)]?.takeIf { homes.ownerOf(it) == null }?.path }
    }

    /**
     * For songs that can't be restored: the file that each one is already, or null. [songs] are the others of the backup,
     * as for [place].
     */
    fun findHere(broken: List<ListedSong>, songs: List<ListedSong>): List<String?> {
        if (broken.isEmpty()) return emptyList()
        val homes = Homes(songs, songs.map(::targetOf))
        val oldPaths = broken.mapTo(HashSet()) { comparableFileName(it.path) }
        return broken.map { song ->
            fun isIt(file: PresentFile) = file.sizeBytes == song.sizeBytes && homes.ownerOf(file).let { it == null || songs[it].crc32 == song.crc32 }
            val oldFile = byPath[comparableFileName(song.path)]
            val copies = byPlace[comparableFileName(song.relativePath + song.fileName)].orEmpty().filter { comparableFileName(it.path) !in oldPaths }
            (if (oldFile != null) listOf(oldFile) else copies).firstOrNull(::isIt)?.path
        }
    }

    /** Null when nothing that is on the phone now speaks for or against the song. */
    private fun placeBesideFiles(index: Int, homes: Homes): SongPlace? {
        val song = homes.songs[index]
        val ownPlace = song.relativePath + song.fileName
        // The song itself, as it is now: a copy on a card does not speak for it.
        val oldFile = byPath[comparableFileName(song.path)]?.takeIf { !homes.isOfAnother(it, index) }
        if (oldFile != null) {
            return if (oldFile.sizeBytes == song.sizeBytes) SongPlace.HereAlready(oldFile.path) else SongPlace.InTheWay(oldFile.path)
        }
        val onPhone = byPath[comparableFileName("$phoneRoot/$ownPlace")]
        val atTarget = byPath[comparableFileName(homes.targets[index].path)]
        val atHome = byPath[comparableFileName(homes.homeOf(index).path)]
        val onCards = byPlace[comparableFileName(ownPlace)].orEmpty()
        val same = (listOfNotNull(onPhone, atTarget, atHome) + onCards)
            .firstOrNull { it.sizeBytes == song.sizeBytes && !homes.isOfAnother(it, index) }
        // Not counted: a different file on a card, as the song goes to the phone, and other songs of this backup.
        val inTheWay = listOfNotNull(onPhone, atTarget).firstOrNull { !homes.isOfAnother(it, index) }
        return when {
            same != null -> SongPlace.HereAlready(same.path)
            inTheWay != null -> SongPlace.InTheWay(inTheWay.path)
            else -> null
        }
    }

    /** The song's home, or the next number when the user has a file with that number. */
    private fun freePlace(index: Int, homes: Homes, added: MutableSet<String>): SongPlace {
        val home = homes.homeOf(index)
        val others = generateSequence(FIRST_NUMBER) { it + 1 }.map { numbered(homes.targets[index], it) }
            .filterNot { homes.isHome(it.path) }
        for (place in sequenceOf(home) + others) {
            val key = comparableFileName(place.path)
            val file = byPath[key]
            if (file == null && added.add(key)) return place
            if (file?.sizeBytes == homes.songs[index].sizeBytes) return SongPlace.HereAlready(file.path)
        }
        error("The numbers don't end")
    }

    /**
     * The place of each song on a phone without any files. A song that was at its place on the phone goes before one
     * that comes from a card or another folder.
     */
    private class Homes(val songs: List<ListedSong>, val targets: List<SongPlace.Add>) {
        private data class Content(val sizeBytes: Long, val crc32: Long)

        private class OnePlace(val firstByContent: HashMap<Content, Int> = HashMap(), var nextNumber: Int = FIRST_NUMBER)

        private val contents = songs.map { Content(it.sizeBytes, it.crc32) }
        private val targetKeys = targets.map { comparableFileName(it.path) }
        private val twins = HashMap<Int, Int>()
        private val numberedHomes = HashMap<Int, SongPlace.Add>()
        private val homeKeys = targetKeys.toHashSet()

        /** Whose file is at a path: the song that goes there, or else the one that was there. */
        private val owners = HashMap<String, Int>()

        val order: List<Int> = songs.indices.sortedBy { if (comparableFileName(songs[it].path) == targetKeys[it]) 0 else 1 }

        init {
            val places = HashMap<String, OnePlace>()
            for (index in order) {
                val place = places.getOrPut(targetKeys[index]) { OnePlace() }
                val first = place.firstByContent.putIfAbsent(contents[index], index)
                if (first != null) {
                    twins[index] = first
                    continue
                }
                if (place.firstByContent.size > 1) numberedHomes[index] = freeHome(targets[index], place)
                owners[comparableFileName(homeOf(index).path)] = index
            }
            for (index in order) owners.putIfAbsent(comparableFileName(songs[index].path), index)
        }

        private fun freeHome(target: SongPlace.Add, place: OnePlace): SongPlace.Add {
            while (true) {
                val home = numbered(target, place.nextNumber++)
                if (homeKeys.add(comparableFileName(home.path))) return home
            }
        }

        /** The song before it in [order] with the same place and content. */
        fun twinOf(index: Int): Int? = twins[index]

        fun homeOf(index: Int): SongPlace.Add = (twins[index] ?: index).let { numberedHomes[it] ?: targets[it] }

        fun isHome(path: String): Boolean = comparableFileName(path) in homeKeys

        /** Whether [file] is another song of the backup, going by its place and size. */
        fun isOfAnother(file: PresentFile, index: Int): Boolean {
            val owner = ownerOf(file) ?: return false
            return contents[owner] != contents[index]
        }

        /** The song of the backup that [file] is, going by its place and size. */
        fun ownerOf(file: PresentFile): Int? = owners[comparableFileName(file.path)]?.takeIf { contents[it].sizeBytes == file.sizeBytes }
    }

    private fun targetOf(song: ListedSong): SongPlace.Add {
        val topFolder = song.relativePath.substringBefore(ZipNameRules.SEPARATOR)
        // In Android's own spelling: some versions compare letter cases here.
        val allowed = (soundFolders + DOWNLOAD).find { it.equals(topFolder, ignoreCase = true) }
        val folder = androidName(
            if (allowed == null) {
                MUSIC + ZipNameRules.SEPARATOR + song.relativePath
            } else {
                allowed + song.relativePath.substring(topFolder.length)
            },
        )
        val fileName = nameOnPhone(androidName(song.fileName))
        return SongPlace.Add(
            path = "$phoneRoot/$folder$fileName",
            relativePath = folder,
            fileName = fileName,
            isDownload = allowed == DOWNLOAD,
            isOtherFolder = allowed == null,
        )
    }

    companion object {
        private const val MUSIC = "Music"
        private const val DOWNLOAD = "Download"
        private const val RECORDINGS = "Recordings"
        private const val ANDROID_12 = 31
        private const val FIRST_NUMBER = 2

        /** What Android's storage allows for one name. */
        private const val MAX_NAME_BYTES = 255

        /** Android writes an underscore for these in a new file's name and folders. */
        private val NOT_IN_NAMES = Regex("[\"*:<>?|]")

        /** [path] may have folders. With Android's spelling a later restore finds the file. */
        private fun androidName(path: String): String = path.replace(NOT_IN_NAMES, "_")

        /** "Song.mp3" as "Song (2).mp3", with a shorter start where the name would be too long. */
        private fun numbered(place: SongPlace.Add, number: Int): SongPlace.Add {
            val dot = place.fileName.lastIndexOf('.')
            var start = if (dot > 0) place.fileName.substring(0, dot) else place.fileName
            val end = " ($number)" + if (dot > 0) place.fileName.substring(dot) else ""
            while (start.isNotEmpty() && (start + end).toByteArray().size > MAX_NAME_BYTES) {
                // Whole characters only: some take two places.
                start = start.substring(0, start.offsetByCodePoints(start.length, -1))
            }
            return place.copy(path = place.path.removeSuffix(place.fileName) + start + end, fileName = start + end)
        }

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
