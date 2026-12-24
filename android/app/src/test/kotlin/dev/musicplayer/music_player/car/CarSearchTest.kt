package dev.musicplayer.music_player.car

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CarSearchTest {
    private val search = CarSearch(CarTestKit.library(), favouritesName = "Favourites")

    private fun songTitles(query: String) = search.search(query).songs.map { it.title }

    @Test
    fun everyWordMustMatchTitleArtistOrAlbum() {
        assertEquals(listOf("Glass Harbour"), songTitles("glass harbour"))
        assertEquals(listOf("Paper Lanterns", "Ember Road"), songTitles("mira vale"))
        assertEquals(listOf("Ember Road"), songTitles("ember night"))
        assertEquals(emptyList<String>(), songTitles("ember hymns"))
    }

    @Test
    fun caseAccentsAndFullWidthLettersAreIgnored() {
        assertEquals(listOf("Café Noir"), songTitles("CAFE"))
        assertEquals(listOf("Glass Harbour"), songTitles("ｇｌａｓｓ ｈａｒｂｏｕｒ"))
        assertEquals(listOf("ほたる"), songTitles("ほたる"))
    }

    @Test
    fun titlesStartingWithTheSearchComeFirst() {
        assertEquals("Ember Road", songTitles("e").first())
    }

    @Test
    fun anAlbumPlaysInTheOrderTheAppSentItsSongs() {
        val tracks = listOf(7L, 3L, 9L).map { CarSong(it, 100 + it, "Song $it", "Mira Vale", "Night Market", 1_000) }
        val library = CarLibrary.NOTHING_FROM_APP.let {
            CarLibrary(
                tracks, it.recentSongIds, it.recentLimit, it.favouriteSongIds, it.playlists, it.smartPlaylists, it.mixes,
                it.folders, it.artists, it.isAiOn, it.playRule,
            )
        }

        assertEquals(
            VoiceMatch.Songs(listOf(7L, 3L, 9L)),
            CarSearch(library, favouritesName = "Favourites").resolve(VoiceRequest("night market")),
        )
    }

    @Test
    fun artistsAndPlaylistsAreFoundByName() {
        val results = search.search("road")

        assertEquals(listOf("Road trip"), results.playlists.map { it.name })
        assertEquals(listOf("Mira Vale"), search.search("mira").artists.map { it.name })
        assertTrue(search.search("favou").hasFavourites)
        assertTrue(search.search("   ").isEmpty)
    }

    @Test
    fun voiceRequestWithNoWordsShufflesEverything() {
        assertEquals(VoiceMatch.ShuffleAll, search.resolve(VoiceRequest("")))
    }

    @Test
    fun voiceRequestPrefersAnExactPlaylistOrArtistName() {
        assertEquals(VoiceMatch.List(CarMediaId.Playlist(9)), search.resolve(VoiceRequest("Road Trip")))
        assertEquals(VoiceMatch.List(CarTestKit.library().artists[0].mediaId), search.resolve(VoiceRequest("mira vale")))
        assertEquals(VoiceMatch.List(CarMediaId.Favourites), search.resolve(VoiceRequest("favourites")))
    }

    @Test
    fun voiceRequestOtherwisePlaysTheMatchingSongs() {
        assertEquals(VoiceMatch.Songs(listOf(3L)), search.resolve(VoiceRequest("glass harbour")))
        assertEquals(VoiceMatch.Songs(listOf(2L)), search.resolve(VoiceRequest("road")))
        assertNull(search.resolve(VoiceRequest("no such song")))
    }

    @Test
    fun voiceRequestFollowsTheKindTheCarHeard() {
        val artist = VoiceRequest("songs by the quiet hours", VoiceRequest.Focus.ARTIST, artist = "The Quiet Hours")
        val song = VoiceRequest("ember road by mira vale", title = "Ember Road", artist = "Mira Vale")
        val playlist = VoiceRequest("my road playlist", VoiceRequest.Focus.PLAYLIST, playlist = "road")

        assertEquals(VoiceMatch.List(CarTestKit.library().artists[2].mediaId), search.resolve(artist))
        assertEquals(VoiceMatch.Songs(listOf(2L)), search.resolve(song))
        assertEquals(VoiceMatch.List(CarMediaId.Playlist(9)), search.resolve(playlist))
    }

    private fun voicePlaylist(name: String, library: CarLibrary = CarTestKit.library()) =
        CarSearch(library, "Favourites").resolve(VoiceRequest(name, VoiceRequest.Focus.PLAYLIST, playlist = name))

    @Test
    fun smartPlaylistsAreFoundLikeOtherPlaylists() {
        val calmEvenings = VoiceMatch.List(CarMediaId.SmartPlaylist(4))

        assertEquals(calmEvenings, voicePlaylist("calm evenings"))
        assertEquals(calmEvenings, voicePlaylist("evenings"))
        assertEquals(calmEvenings, search.resolve(VoiceRequest("calm evenings")))
        assertEquals(calmEvenings, search.resolve(VoiceRequest("evenings")))
    }

    @Test
    fun smartPlaylistsAreFoundWhileTheAiFeaturesAreOff() {
        val library = CarTestKit.library(isAiOn = false)

        assertEquals(VoiceMatch.List(CarMediaId.SmartPlaylist(4)), voicePlaylist("calm evenings", library))
        assertEquals(1, CarSearch(library, "Favourites").search("calm").smartPlaylists.size)
    }

    @Test
    fun aPlaylistWithoutSongsDoesNotKeepItsNamesakeFromPlaying() {
        // Also one whose only song is gone from the phone.
        for (songIds in listOf(emptyList(), listOf(77L))) {
            val library = CarTestKit.library(smartPlaylists = listOf(CarPlaylist(20, "Mira Vale", songIds)))
            val artist = CarSearch(CarTestKit.library(), "Favourites").resolve(VoiceRequest("mira vale"))

            assertEquals(artist, voicePlaylist("mira vale", library))
            assertEquals(artist, CarSearch(library, "Favourites").resolve(VoiceRequest("mira vale")))
        }
    }

    @Test
    fun aNormalPlaylistWinsOverASmartOneOfTheSameMatch() {
        fun library(vararg smart: String) =
            CarTestKit.library(smartPlaylists = smart.mapIndexed { i, name -> CarPlaylist(20L + i, name, listOf(5)) })

        assertEquals(VoiceMatch.List(CarMediaId.Playlist(9)), voicePlaylist("road trip", library("Road trip")))
        assertEquals(VoiceMatch.List(CarMediaId.Playlist(9)), voicePlaylist("road", library("Road songs")))
        // The whole name is the better match.
        assertEquals(VoiceMatch.List(CarMediaId.SmartPlaylist(20)), voicePlaylist("road", library("Road")))
    }
}
