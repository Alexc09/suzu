package dev.musicplayer.music_player.car

import dev.musicplayer.music_player.extras.QueueList
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import kotlin.random.Random

/** The car still shows rows from before the app sent a changed library. */
@RunWith(RobolectricTestRunner::class)
class CarChangedLibraryTest {
    private val calm = CarMix("Calm · Glass Harbour & more", listOf(3, 2), id = 6, name = "Calm")
    private val party = CarMix("Party · Paper Lanterns & more", listOf(1, 5), id = 7, name = "Party")
    private val before = library(CarTestKit.library().artists, CarTestKit.library().folders, listOf(calm, party))

    /** More songs by Aoi and in the music root: the app lists the largest first. */
    private val after = library(
        artists = listOf(CarArtist("Aoi", listOf(5, 4, 3)), CarArtist("Mira Vale", listOf(2, 1))),
        folders = before.folders.reversed(),
        mixes = listOf(party, calm),
    )

    private fun library(artists: List<CarArtist>, folders: List<CarFolder>, mixes: List<CarMix>) = CarLibrary(
        songs = CarTestKit.songs, recentSongIds = emptyList(), recentLimit = 50, favouriteSongIds = emptyList(),
        playlists = emptyList(), smartPlaylists = emptyList(), mixes = mixes, folders = folders, artists = artists,
        isAiOn = true, playRule = CarPlayRule(countMinSeconds = 30, countMinPercent = 50),
    )

    /** The row [title] under [list], as the car showed it [before]. */
    private fun shownRow(list: CarMediaId, title: String): CarMediaId {
        val row = CarTestKit.tree(before).children(list)!!.first { it.mediaMetadata.title == title }
        return requireNotNull(CarMediaId.parse(row.mediaId))
    }

    private fun songIdsPlayed(row: CarMediaId, library: CarLibrary = after) =
        CarTestKit.tree(library).queueFor(row, Random(1))?.songs?.map { it.id }

    @Test
    fun aSongInAnOpenArtistOrFolderPlaysWithTheRestOfIt() {
        val artist = shownRow(CarMediaId.Artists, "Mira Vale")
        assertEquals(listOf(2L, 1L), songIdsPlayed(shownRow(artist, "Ember Road")))
        assertEquals(QueueList("artist", "Mira Vale"), CarTestKit.tree(after).queueListOf(artist))
        val folder = shownRow(CarMediaId.Folders, "Anime › OST")
        assertEquals(listOf(2L, 1L, 5L), songIdsPlayed(shownRow(folder, "Ember Road")))
        val root = shownRow(CarMediaId.Folders, "Songs directly in Music")
        assertEquals(listOf(4L, 3L), songIdsPlayed(shownRow(root, "Café Noir")))
    }

    @Test
    fun aFolderStaysTheSameWhenItsFirstSongIsInAnotherTopFolder() {
        val root = shownRow(CarMediaId.Folders, "Songs directly in Music")
        val joined = library(after.artists, listOf(CarFolder("Download", "", listOf(5, 4, 3))), emptyList())
        assertEquals(listOf(5L, 4L, 3L), songIdsPlayed(root, joined))
    }

    @Test
    fun aSongOfAnArtistThatIsGonePlaysAlone() {
        val song = shownRow(shownRow(CarMediaId.Artists, "The Quiet Hours"), "Glass Harbour")
        assertEquals(listOf(3L), songIdsPlayed(song))
        assertEquals(QueueList("other", "Glass Harbour"), CarTestKit.tree(after).queueListOf(song))
    }

    @Test
    fun aMixRowPlaysTheMixWithThatTitle() {
        val row = shownRow(CarMediaId.MixesTab, calm.title)
        assertEquals(calm.songIds, songIdsPlayed(row))

        // Songs were grouped again: its number is another mix's now.
        val renumbered = library(emptyList(), emptyList(), listOf(party.copy(id = 6), calm.copy(id = 7)))
        assertEquals(calm.songIds, songIdsPlayed(row, renumbered))
        assertNull(songIdsPlayed(row, library(emptyList(), emptyList(), listOf(party.copy(id = 6)))))
    }

    @Test
    fun mixesWithTheSameTitleAreToldApart() {
        val twin = calm.copy(songIds = listOf(5, 4), id = 8)
        val rows = CarTestKit.tree(library(emptyList(), emptyList(), listOf(calm, twin))).children(CarMediaId.MixesTab)!!
        val turned = library(emptyList(), emptyList(), listOf(twin, calm))
        assertEquals(
            listOf(calm.songIds, twin.songIds),
            rows.map { songIdsPlayed(requireNotNull(CarMediaId.parse(it.mediaId)), turned) },
        )
    }
}
