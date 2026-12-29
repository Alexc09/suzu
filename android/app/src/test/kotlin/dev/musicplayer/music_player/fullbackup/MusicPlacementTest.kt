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
        MusicPlacement(present.toList(), phone, MusicPlacement.soundFoldersOf(androidVersion), ::nameOnPhone).place(songs)

    private fun nameOnPhone(fileName: String) = if (fileName.endsWith(".mp4")) "$fileName.m4a" else fileName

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
    fun aNameThatAndroidMakesLongerIsFoundAgain() {
        val video = song("$phone/Songs/one.mp4")
        val target = "$phone/Music/Songs/one.mp4.m4a"
        val added = SongPlace.Add(target, "Music/Songs/", "one.mp4.m4a", isDownload = false, isOtherFolder = true)
        assertEquals(added, place(video))
        assertEquals(SongPlace.HereAlready(target), place(video, PresentFile(target, 5)))
        // Copied to the phone by the user, with its own name.
        val copied = PresentFile("$phone/Songs/one.mp4", 5)
        assertEquals(SongPlace.HereAlready(copied.path), place(video, copied))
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

    private fun numbered(name: String, relativePath: String = "Music/") =
        SongPlace.Add("$phone/$relativePath$name", relativePath, name, isDownload = false, isOtherFolder = false)

    @Test
    fun theSameSongTwiceIsWrittenOnce() {
        val twins = listOf(song("$phone/Music/one.mp3"), song("$card/Music/one.mp3"))
        assertEquals(listOf(added("Music/"), SongPlace.Twin(0, added("Music/"))), place(twins))
        assertEquals(listOf(SongPlace.Twin(1, added("Music/")), added("Music/")), place(twins.reversed()))
        val own = PresentFile("$phone/Music/one.mp3", 9)
        assertEquals(List(2) { SongPlace.InTheWay(own.path) }, place(twins, own))
    }

    @Test
    fun twoDifferentSongsForOnePlaceBothComeBack() {
        // Same size, other content: the checksum tells. The phone's own song keeps its name in any order.
        for (cardSong in listOf(song("$card/Music/one.mp3", crc32 = 8), song("$card/Music/one.mp3", sizeBytes = 6))) {
            val songs = listOf(song("$phone/Music/one.mp3"), cardSong)
            val places = listOf(added("Music/"), numbered("one (2).mp3"))
            assertEquals(places, place(songs))
            assertEquals(places.reversed(), place(songs.reversed()))
        }
    }

    @Test
    fun aSecondRestoreFindsWhatTheFirstWrote() {
        val songs = listOf(
            song("$card/Music/one.mp3", crc32 = 8),
            song("$phone/Music/one.mp3"),
            song("/storage/9999-0000/Music/one.mp3", sizeBytes = 6),
            // Has the number already that another song would get.
            song("$card/Music/one (2).mp3", crc32 = 9),
            song("$phone/Songs/one.mp3"),
            song("$phone/Music/Songs/one.mp3", crc32 = 3),
        )
        val fresh = place(songs)
        assertEquals(6, fresh.map { it.path }.toSet().size)
        assertEquals("$phone/Music/one.mp3", fresh[1].path)
        assertEquals("$phone/Music/one (2).mp3", fresh[3].path)
        assertEquals("$phone/Music/Songs/one.mp3", fresh[5].path)
        // Whichever songs were written before the first restore ended.
        for (written in 0 until (1 shl songs.size)) {
            val present = songs.indices.filter { written shr it and 1 == 1 }.map { PresentFile(fresh[it].path, songs[it].sizeBytes) }
            val expected = songs.indices.map { if (written shr it and 1 == 1) SongPlace.HereAlready(fresh[it].path) else fresh[it] }
            assertEquals("$written", expected, place(songs, *present.toTypedArray()))
        }
    }

    @Test
    fun aSongOnThePhoneIsNotTakenForTheOneFromTheCard() {
        // The user's phone still has its song; the one of the card, as large, is missing.
        val own = PresentFile("$phone/Music/one.mp3", 5)
        val songs = listOf(song("$card/Music/one.mp3", crc32 = 8), song("$phone/Music/one.mp3"))
        assertEquals(listOf(numbered("one (2).mp3"), SongPlace.HereAlready(own.path)), place(songs, own))
        val onCard = PresentFile("$card/Music/one.mp3", 5)
        assertEquals(listOf(SongPlace.HereAlready(onCard.path), added("Music/")), place(songs, onCard))
    }

    @Test
    fun onlyAFileOfTheUserLeavesASongOut() {
        val songs = listOf(song("$phone/Music/one.mp3"), song("$card/Music/one.mp3", sizeBytes = 6))
        val own = PresentFile("$phone/Music/one.mp3", 9)
        assertEquals(List(2) { SongPlace.InTheWay(own.path) }, place(songs, own))
        // A number that the user has is not used, and found again afterwards.
        val second = PresentFile("$phone/Music/one (2).mp3", 9)
        assertEquals(listOf(added("Music/"), numbered("one (3).mp3")), place(songs, second))
        val third = PresentFile("$phone/Music/one (3).mp3", 6)
        assertEquals(SongPlace.HereAlready(third.path), place(songs, second, third)[1])
    }

    @Test
    fun aLongNameGetsItsNumberToo() {
        val name = "é".repeat(125) + ".mp3"
        val places = place(listOf(song("$phone/Music/$name"), song("$card/Music/$name", crc32 = 8)))
        assertEquals(numbered("é".repeat(123) + " (2).mp3"), places[1])
    }

    @Test
    fun namesThatAndroidChanges() {
        val own = song("$phone/Music/What?/a:b.mp3")
        assertEquals(numbered("a_b.mp3", "Music/What_/"), place(own))
        val restored = PresentFile("$phone/Music/What_/a_b.mp3", 5)
        assertEquals(SongPlace.HereAlready(restored.path), place(own, restored))
    }

    @Test(timeout = 20_000)
    fun manySongsForOnePlace() {
        val songs = List(50_000) { song("$card/Music/one.mp3", crc32 = it.toLong()) }
        assertEquals("one (50000).mp3", (place(songs).last() as SongPlace.Add).fileName)
    }

    @Test
    fun aFileAtTheSongsOwnOldPathDecidesAlone() {
        val own = song("$phone/Music/one.mp3")
        val copy = song("$card/Music/one.mp3")
        val edited = PresentFile(own.path, 9)
        val onCard = PresentFile(copy.path, 5)
        assertEquals(listOf(SongPlace.InTheWay(edited.path), SongPlace.HereAlready(onCard.path)), place(listOf(own, copy), edited, onCard))
        assertEquals(listOf(SongPlace.HereAlready(onCard.path), SongPlace.InTheWay(edited.path)), place(listOf(copy, own), edited, onCard))
        // Not when that file is another song of the backup, which an earlier restore put there.
        val other = song("$phone/Music/two.mp3", sizeBytes = 6).copy(path = own.path)
        assertEquals(numbered("two.mp3"), place(listOf(own, other), PresentFile(own.path, 5))[1])
    }
}
