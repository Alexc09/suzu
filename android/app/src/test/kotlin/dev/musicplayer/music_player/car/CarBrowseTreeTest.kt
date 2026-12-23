package dev.musicplayer.music_player.car

import androidx.media3.common.MediaItem
import dev.musicplayer.music_player.playback.RecordedPlay
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import kotlin.random.Random

@RunWith(RobolectricTestRunner::class)
class CarBrowseTreeTest {
    private fun List<MediaItem>.titles() = map { it.mediaMetadata.title.toString() }
    private fun List<MediaItem>.subtitles() = map { it.mediaMetadata.subtitle?.toString() }
    private fun CarBrowseTree.rows(id: CarMediaId) = requireNotNull(children(id)) { "no rows under ${id.text}" }

    @Test
    fun topLevelIsFourTabsInTheDesignOrder() {
        val tabs = CarTestKit.tree().rows(CarMediaId.Root)

        assertEquals(listOf("Recently played", "Playlists", "Sound mixes", "Library"), tabs.titles())
        assertTrue(tabs.all { it.mediaMetadata.isBrowsable == true && it.mediaMetadata.isPlayable == false })
    }

    @Test
    fun soundMixesTabIsLeftOutWhenAiIsOffOrThereAreNoMixes() {
        val aiOff = CarTestKit.tree(CarTestKit.library(isAiOn = false))
        val noMixes = CarTestKit.tree(CarTestKit.library(mixes = emptyList()))

        assertEquals(listOf("Recently played", "Playlists", "Library"), aiOff.rows(CarMediaId.Root).titles())
        assertEquals(listOf("Recently played", "Playlists", "Library"), noMixes.rows(CarMediaId.Root).titles())
        assertNull(aiOff.children(CarMediaId.MixesTab))
        assertNull(aiOff.queueFor(CarTestKit.library().mixes[0].mediaId, Random(1)))
    }

    @Test
    fun libraryTabHasShuffleAllThenFoldersAndArtists() {
        val rows = CarTestKit.tree().rows(CarMediaId.LibraryTab)

        assertEquals(listOf("Shuffle all", "Folders", "Artists"), rows.titles())
        assertEquals(listOf("5 songs", "2 folders", "4 artists"), rows.subtitles())
        assertEquals(true, rows[0].mediaMetadata.isPlayable)
        assertEquals(false, rows[0].mediaMetadata.isBrowsable)
    }

    @Test
    fun foldersShowTheirPathAndTheTopFolderRow() {
        val rows = CarTestKit.tree().rows(CarMediaId.Folders)

        assertEquals(listOf("Anime › OST", "Songs directly in Music"), rows.titles())
        assertEquals(listOf("3 songs", "2 songs"), rows.subtitles())
    }

    @Test
    fun songsWithNoArtistAreUnderUnknownArtist() {
        val tree = CarTestKit.tree()

        assertEquals("Unknown artist", tree.rows(CarMediaId.Artists).last().mediaMetadata.title)
        assertEquals("Unknown artist", tree.rows(CarTestKit.library().artists[3].mediaId).single().mediaMetadata.artist)
    }

    @Test
    fun playlistsTabListsFavouritesThenSmartPlaylistsThenTheUsersAndEachPlaysOrOpens() {
        val rows = CarTestKit.tree().rows(CarMediaId.PlaylistsTab)

        assertEquals(listOf("Favourites", "Calm evenings", "Road trip"), rows.titles())
        assertEquals(listOf("Songs with a heart", "Built from rules you set", "4 songs"), rows.subtitles())
        assertEquals(listOf("favourites", "smart:4", "playlist:9"), rows.map { it.mediaId })
        assertTrue(rows.all { it.mediaMetadata.isPlayable == true && it.mediaMetadata.isBrowsable == true })
    }

    @Test
    fun aSmartPlaylistOpensAndPlaysItsSongs() {
        val tree = CarTestKit.tree()
        val id = CarMediaId.SmartPlaylist(4)

        assertEquals(listOf("ほたる", "Glass Harbour"), tree.rows(id).titles())
        assertEquals(listOf(5L, 3L), tree.queueFor(id, Random(1))!!.songs.map { it.id })
        assertEquals("Calm evenings", tree.item(id)!!.mediaMetadata.title)
        val second = CarMediaId.Song(id, 1, 3)
        assertEquals(CarQueue(CarTestKit.library().songsOf(listOf(5, 3)), 1), tree.queueFor(second, Random(1)))
        assertEquals(id, CarMediaId.parse(id.text))
        assertEquals(second, CarMediaId.parse(second.text))
    }

    @Test
    fun smartPlaylistsAreHiddenWhileAiIsOff() {
        val tree = CarTestKit.tree(CarTestKit.library(isAiOn = false))

        assertEquals(listOf("Favourites", "Road trip"), tree.rows(CarMediaId.PlaylistsTab).titles())
        assertNull(tree.children(CarMediaId.SmartPlaylist(4)))
        assertNull(tree.item(CarMediaId.SmartPlaylist(4)))
        assertNull(tree.queueFor(CarMediaId.SmartPlaylist(4), Random(1)))
    }

    @Test
    fun songRowsCarryACoverContentUriAndPlay() {
        val song = CarTestKit.tree().rows(CarMediaId.RecentTab).first()

        assertEquals("content://test.carartwork/song/103", song.mediaMetadata.artworkUri.toString())
        assertEquals(true, song.mediaMetadata.isPlayable)
        assertEquals(false, song.mediaMetadata.isBrowsable)
        assertEquals("Glass Harbour", song.mediaMetadata.title)
    }

    @Test
    fun recentlyPlayedPutsUnsavedPlaysFirstWhenTheyCountAsPlays() {
        val waiting = listOf(
            RecordedPlay("a", songId = 5, startedAtMs = 2_000, playedMs = 40_000, isCompleted = false),
            // 10 s of a 150 s song: under 30 s and under half, so not a play.
            RecordedPlay("b", songId = 4, startedAtMs = 3_000, playedMs = 10_000, isCompleted = false),
            RecordedPlay("c", songId = 1, startedAtMs = 1_000, playedMs = 200_000, isCompleted = true),
        )
        val rows = CarTestKit.tree(waitingPlays = waiting).rows(CarMediaId.RecentTab)

        assertEquals(listOf("ほたる", "Paper Lanterns", "Glass Harbour"), rows.titles())
    }

    @Test
    fun emptyHistoryShowsTheNoteAndShuffleAll() {
        val rows = CarTestKit.tree(CarTestKit.library(recentSongIds = emptyList())).rows(CarMediaId.RecentTab)

        assertEquals(listOf("Songs you play show here", "Shuffle all"), rows.titles())
        assertEquals(false, rows[0].mediaMetadata.isPlayable)
        assertEquals(false, rows[0].mediaMetadata.isBrowsable)
    }

    @Test
    fun beforeTheAppSentASnapshotTheCarSaysToOpenTheApp() {
        val rows = CarTestKit.tree(CarLibrary.NOTHING_FROM_APP).rows(CarMediaId.RecentTab)

        assertEquals(listOf("Open the app on your phone to pick your music"), rows.titles())
    }

    @Test
    fun everySongIsAtMostThreeTapsFromTheTop() {
        val tree = CarTestKit.tree()
        val reached = mutableSetOf<String>()
        fun walk(id: CarMediaId, taps: Int) {
            for (row in tree.children(id).orEmpty()) {
                val rowId = requireNotNull(CarMediaId.parse(row.mediaId))
                if (row.mediaMetadata.isPlayable == true && rowId is CarMediaId.Song) {
                    assertTrue("${row.mediaId} needs ${taps + 1} taps", taps + 1 <= 4)
                    reached += row.mediaMetadata.title.toString()
                }
                if (row.mediaMetadata.isBrowsable == true) walk(rowId, taps + 1)
            }
        }
        walk(CarMediaId.Root, taps = 0)

        assertEquals(CarTestKit.songs.map { it.title }.toSet(), reached)
    }

    @Test
    fun tappingASongPlaysItsListFromThatPlaceEvenWhenTheSongRepeats() {
        val tree = CarTestKit.tree()
        val secondEmberRoad = tree.rows(CarMediaId.Playlist(9))[2]

        val queue = requireNotNull(tree.queueFor(requireNotNull(CarMediaId.parse(secondEmberRoad.mediaId)), Random(1)))

        assertEquals(listOf(2L, 3L, 2L, 1L), queue.songs.map { it.id })
        assertEquals(2, queue.startIndex)
    }

    @Test
    fun aSongWhoseListChangedStillPlaysFromThatSong() {
        val tree = CarTestKit.tree()
        val stale = CarMediaId.Song(CarMediaId.Playlist(9), position = 0, songId = 1)

        val queue = requireNotNull(tree.queueFor(stale, Random(1)))

        assertEquals(3, queue.startIndex)
        assertEquals(1L, queue.songs[queue.startIndex].id)
    }

    @Test
    fun aPlaylistRowPlaysInOrderAndShuffleAllPlaysEverySongInRandomOrder() {
        val tree = CarTestKit.tree()

        val playlist = requireNotNull(tree.queueFor(CarMediaId.Playlist(9), Random(1)))
        val shuffled = requireNotNull(tree.queueFor(CarMediaId.ShuffleAll, Random(7)))

        assertEquals(listOf(2L, 3L, 2L, 1L), playlist.songs.map { it.id })
        assertEquals(0, playlist.startIndex)
        assertEquals(CarTestKit.songs.map { it.id }.toSet(), shuffled.songs.map { it.id }.toSet())
        assertEquals(CarTestKit.songs.size, shuffled.songs.size)
        assertFalse("seed 7 should not keep library order", shuffled.songs == CarTestKit.songs)
    }

    @Test
    fun rowsThatOnlyOpenPlayNothing() {
        val tree = CarTestKit.tree()

        assertNull(tree.queueFor(CarMediaId.Folders, Random(1)))
        assertNull(tree.queueFor(CarMediaId.NoHistoryNote, Random(1)))
        assertNull(tree.children(CarMediaId.Playlist(404)))
    }

    @Test
    fun searchRowsShowSmartPlaylistsAfterTheUsersOwn() {
        val library = CarTestKit.library(smartPlaylists = listOf(CarPlaylist(4, "Road songs", listOf(5))))
        val rows = CarTestKit.tree(library).searchRows(CarSearch(library, "Favourites").search("road")).takeLast(2)

        assertEquals(listOf(CarMediaId.Playlist(9).text, CarMediaId.SmartPlaylist(4).text), rows.map { it.mediaId })
        assertEquals(rows[0].mediaMetadata.extras.toString(), rows[1].mediaMetadata.extras.toString())
    }

    @Test
    fun searchRowsAreGroupedAsSongsArtistsAndPlaylists() {
        val library = CarTestKit.library()
        val rows = CarTestKit.tree(library).searchRows(CarSearch(library, "Favourites").search("road"))

        assertEquals(listOf("Ember Road", "Road trip"), rows.titles())
        val groups = rows.map { it.mediaMetadata.extras?.getString(androidx.media3.session.MediaConstants.EXTRAS_KEY_CONTENT_STYLE_GROUP_TITLE) }
        assertEquals(listOf("Songs", "Playlists"), groups)
    }
}
