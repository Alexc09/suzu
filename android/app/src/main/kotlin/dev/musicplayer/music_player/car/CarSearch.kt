package dev.musicplayer.music_player.car

import java.text.Normalizer

/** What the car found for a typed search: each group best first. */
data class CarSearchResults(
    val songs: List<CarSong>,
    val artists: List<CarArtist>,
    val playlists: List<CarPlaylist>,
    /** Empty while the AI features are off. */
    val smartPlaylists: List<CarPlaylist>,
    /** Favourites, when its name matches. */
    val hasFavourites: Boolean,
) {
    val isEmpty
        get() = songs.isEmpty() && artists.isEmpty() && playlists.isEmpty() && smartPlaylists.isEmpty() && !hasFavourites
}

/**
 * A voice request ("Play Glass Harbour", "Play songs by Mira Vale"). The car may add what kind of thing
 * it heard (Android's MediaStore.EXTRA_MEDIA_* extras); [query] is the whole spoken text.
 */
data class VoiceRequest(
    val query: String,
    val focus: Focus = Focus.ANY,
    val artist: String? = null,
    val playlist: String? = null,
    val title: String? = null,
) {
    enum class Focus { ANY, ARTIST, PLAYLIST, SONG }
}

/** What a voice request plays: a list from the browse tree, all matching songs, or Shuffle all. */
sealed interface VoiceMatch {
    data class List(val list: CarMediaId.SongList) : VoiceMatch
    data class Songs(val songIds: kotlin.collections.List<Long>) : VoiceMatch
    data object ShuffleAll : VoiceMatch
}

/**
 * The car's search, for typed and voice search. Every typed word must appear in the song's
 * title, artist or album (or the artist's or playlist's name); case, accents and full-width
 * letters are ignored. Titles that start with the search come first, then the library order.
 */
class CarSearch(private val library: CarLibrary, private val favouritesName: String) {
    private val foldedSongs: kotlin.collections.List<Pair<CarSong, String>> by lazy {
        library.songs.map { it to fold("${it.title} ${it.artist} ${it.album}") }
    }

    fun search(query: String): CarSearchResults {
        val words = wordsOf(query)
        if (words.isEmpty()) return CarSearchResults(emptyList(), emptyList(), emptyList(), emptyList(), false)
        val folded = words.joinToString(" ")
        val songs = foldedSongs
            .filter { (_, text) -> words.all(text::contains) }
            .sortedBy { (song, _) -> if (fold(song.title).startsWith(folded)) 0 else 1 }
            .map { it.first }
            .take(MAX_SONGS)
        val artists = library.artists
            .filter { it.name.isNotEmpty() && containsAll(it.name, words) }
            .take(MAX_GROUPS)
        fun named(playlists: kotlin.collections.List<CarPlaylist>) =
            playlists.filter { containsAll(it.name, words) }.take(MAX_GROUPS)
        return CarSearchResults(
            songs, artists, named(library.playlists), named(library.shownSmartPlaylists), containsAll(favouritesName, words),
        )
    }

    /** The best thing to play for [request], or null when nothing matches. */
    fun resolve(request: VoiceRequest): VoiceMatch? {
        if (request.query.isBlank() && request.artist == null && request.playlist == null && request.title == null) {
            return VoiceMatch.ShuffleAll
        }
        if (request.focus == VoiceRequest.Focus.PLAYLIST || request.playlist != null) {
            playlistNamed(request.playlist ?: request.query, isExactOnly = false)?.let { return it }
        }
        if (request.focus == VoiceRequest.Focus.ARTIST || (request.artist != null && request.title == null)) {
            artistNamed(request.artist ?: request.query, isExactOnly = false)?.let { return it }
        }
        if (request.title != null) {
            songsMatching(listOfNotNull(request.title, request.artist).joinToString(" "))?.let { return it }
        }
        val query = request.query
        return playlistNamed(query, isExactOnly = true)
            ?: artistNamed(query, isExactOnly = true)
            ?: songsMatching(query)
            ?: artistNamed(query, isExactOnly = false)
            ?: playlistNamed(query, isExactOnly = false)
    }

    private fun songsMatching(query: String): VoiceMatch? =
        search(query).songs.takeIf { it.isNotEmpty() }?.let { songs -> VoiceMatch.Songs(songs.map { it.id }) }

    /** A whole name before a part of one; of the same match, the user's playlist before the smart one. */
    private fun playlistNamed(name: String, isExactOnly: Boolean): VoiceMatch? {
        val folded = fold(name)
        if (folded.isEmpty()) return null
        if (fold(favouritesName) == folded) return VoiceMatch.List(CarMediaId.Favourites)
        val words = wordsOf(name)
        return playlistWhere { fold(it) == folded } ?: if (isExactOnly) null else playlistWhere { containsAll(it, words) }
    }

    private fun playlistWhere(isMatch: (name: String) -> Boolean): VoiceMatch? {
        // One without songs has nothing to play: an artist or a song of that name may.
        fun isFound(playlist: CarPlaylist) = isMatch(playlist.name) && library.songsOf(playlist.songIds).isNotEmpty()
        val list = library.playlists.firstOrNull(::isFound)?.let { CarMediaId.Playlist(it.id) }
            ?: library.shownSmartPlaylists.firstOrNull(::isFound)?.let { CarMediaId.SmartPlaylist(it.id) }
        return list?.let { VoiceMatch.List(it) }
    }

    private fun artistNamed(name: String, isExactOnly: Boolean): VoiceMatch? {
        val folded = fold(name)
        if (folded.isEmpty()) return null
        val artist = library.artists.firstOrNull { it.name.isNotEmpty() && fold(it.name) == folded }
            ?: library.artists.firstOrNull { !isExactOnly && it.name.isNotEmpty() && containsAll(it.name, wordsOf(name)) }
        return artist?.let { VoiceMatch.List(it.mediaId) }
    }

    private fun containsAll(text: String, words: kotlin.collections.List<String>): Boolean {
        if (words.isEmpty()) return false
        val folded = fold(text)
        return words.all(folded::contains)
    }

    companion object {
        /** Android Auto shows a short list; more rows only slow the car down. */
        const val MAX_SONGS = 50
        const val MAX_GROUPS = 10

        /** Latin accents only: Japanese voicing marks (が) and Korean letters must stay. */
        private val marks = Regex("[\\u0300-\\u036f]+")
        private val notLetterOrDigit = Regex("[^\\p{L}\\p{N}]+")

        /** Lower case, no accents, full-width letters as normal ones, punctuation as spaces. */
        fun fold(text: String): String {
            val compatible = Normalizer.normalize(text, Normalizer.Form.NFKC).lowercase()
            val unaccented = Normalizer.normalize(compatible, Normalizer.Form.NFKD).replace(marks, "")
            val composed = Normalizer.normalize(unaccented, Normalizer.Form.NFC)
            return composed.replace(notLetterOrDigit, " ").trim()
        }

        fun wordsOf(text: String): kotlin.collections.List<String> = fold(text).split(' ').filter { it.isNotEmpty() }
    }
}
