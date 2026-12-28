package dev.musicplayer.music_player.fullbackup

import org.junit.Assert.assertEquals
import org.junit.Test

class MusicPlacementTest {
    private val phone = "/storage/emulated/0"
    private val card = "/storage/1A2B-3C4D"

    private fun song(path: String, sizeBytes: Long = 5, crc32: Long = 7): ListedSong {
        val planned = FullBackupPlan(NAME_RULES).plan(listOf(path)).single()
        return ListedSong(planned.entry, path, planned.relativePath, planned.fileName, sizeBytes, crc32)
    }

    private fun place(songs: List<ListedSong>, vararg present: PresentFile, androidVersion: Int = 34) =
        MusicPlacement(present.toList(), phone, MusicPlacement.soundFoldersOf(androidVersion)).place(songs)

    private fun place(song: ListedSong, vararg present: PresentFile, androidVersion: Int = 34) =
        place(listOf(song), *present, androidVersion = androidVersion).single()

    private fun added(relativePath: String, isDownload: Boolean = false, isOtherFolder: Boolean = false) =
        SongPlace.Add("$phone/${relativePath}one.mp3", relativePath, "one.mp3", isDownload, isOtherFolder)

    @Test
    fun ownFolder() {
        assertEquals(added("Music/Pop/"), place(song("$phone/Music/Pop/one.mp3")))
        assertEquals(added("Podcasts/"), place(song("$phone/Podcasts/one.mp3")))
        assertEquals(added("Music/pop/"), place(song("$phone/music/pop/one.mp3")))
        // From a card to the phone's own storage.
        assertEquals(added("Music/Pop/"), place(song("$card/Music/Pop/one.mp3")))
    }

    @Test
    fun recordingsNeedAndroid12() {
        assertEquals(added("Recordings/"), place(song("$phone/Recordings/one.mp3"), androidVersion = 31))
        assertEquals(added("Music/Recordings/", isOtherFolder = true), place(song("$phone/Recordings/one.mp3"), androidVersion = 30))
    }

    @Test
    fun download() {
        assertEquals(added("Download/New/", isDownload = true), place(song("$phone/Download/New/one.mp3")))
    }

    @Test
    fun anotherTopFolderGoesBelowMusic() {
        assertEquals(added("Music/Songs/Rock/", isOtherFolder = true), place(song("$phone/Songs/Rock/one.mp3")))
        assertEquals(added("Music/", isOtherFolder = true), place(song("$phone/one.mp3")))
        assertEquals(added("Music/Musical/", isOtherFolder = true), place(song("$phone/Musical/one.mp3")))
    }

    @Test
    fun sameNameAndSizeStays() {
        val own = PresentFile("$phone/Music/pop/ONE.mp3", 5)
        assertEquals(SongPlace.HereAlready(own.path), place(song("$phone/Music/Pop/one.mp3"), own))
        // Never moved out of a folder that the app can't write to.
        val old = PresentFile("$phone/Songs/one.mp3", 5)
        assertEquals(SongPlace.HereAlready(old.path), place(song("$phone/Songs/one.mp3"), old))
        // Restored below Music before.
        val restored = PresentFile("$phone/Music/Songs/one.mp3", 5)
        assertEquals(SongPlace.HereAlready(restored.path), place(song("$phone/Songs/one.mp3"), restored))
    }

    @Test
    fun anotherSizeIsInTheWay() {
        val own = PresentFile("$phone/Music/one.mp3", 6)
        assertEquals(SongPlace.InTheWay(own.path), place(song("$phone/Music/one.mp3"), own))
        val atTarget = PresentFile("$phone/Music/Songs/one.mp3", 6)
        assertEquals(SongPlace.InTheWay(atTarget.path), place(song("$phone/Songs/one.mp3"), atTarget))
        val onItsCard = PresentFile("$card/Music/one.mp3", 6)
        assertEquals(SongPlace.InTheWay(onItsCard.path), place(song("$card/Music/one.mp3"), onItsCard))
    }

    @Test
    fun onACardAlreadyCountsAsHere() {
        val onCard = PresentFile("$card/Music/one.mp3", 5)
        assertEquals(SongPlace.HereAlready(onCard.path), place(song("$phone/Music/one.mp3"), onCard))
        assertEquals(SongPlace.HereAlready(onCard.path), place(song("/storage/9999-0000/Music/one.mp3"), onCard))
    }

    @Test
    fun aDifferentSongOnACardIsNotInTheWay() {
        assertEquals(added("Music/"), place(song("$phone/Music/one.mp3"), PresentFile("$card/Music/one.mp3", 6)))
    }

    @Test
    fun twinsOnPhoneAndCardEachStay() {
        val present = arrayOf(PresentFile("$phone/Music/one.mp3", 5), PresentFile("$card/Music/one.mp3", 5))
        val places = place(listOf(song("$card/Music/one.mp3"), song("$phone/Music/one.mp3")), *present)
        assertEquals(listOf("$card/Music/one.mp3", "$phone/Music/one.mp3"), places.map { it.path })
    }

    @Test
    fun twoSongsOfTheBackupForOnePlace() {
        val first = song("$phone/Music/one.mp3")
        val target = "$phone/Music/one.mp3"
        assertEquals(listOf(added("Music/"), SongPlace.HereAlready(target)), place(listOf(first, song("$card/Music/one.mp3"))))
        // Same size, other content: the checksum tells.
        assertEquals(listOf(added("Music/"), SongPlace.InTheWay(target)), place(listOf(first, song("$card/Music/one.mp3", crc32 = 8))))
    }
}
