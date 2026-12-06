package dev.musicplayer.music_player.car

/**
 * The media ids of the car's browse tree. A song row names the list it is in and its place
 * there, so tapping it plays that list from that song with one queue change.
 *
 * Plain numbers stay the app's own queue items (our song id), so they never clash with these.
 */
sealed interface CarMediaId {
    val text: String

    /** A list of songs the car can play from: a tab entry, playlist, smart playlist, mix, folder or artist. */
    sealed interface SongList : CarMediaId

    data object Root : CarMediaId { override val text = "root" }
    data object RecentTab : SongList { override val text = "recent" }
    data object PlaylistsTab : CarMediaId { override val text = "playlists" }
    data object MixesTab : CarMediaId { override val text = "mixes" }
    data object LibraryTab : CarMediaId { override val text = "library" }
    data object ShuffleAll : CarMediaId { override val text = "shuffle-all" }
    data object Folders : CarMediaId { override val text = "folders" }
    data object Artists : CarMediaId { override val text = "artists" }
    data object Favourites : SongList { override val text = "favourites" }

    /** The "Songs you play show here" row of an empty Recently played; it does nothing. */
    data object NoHistoryNote : CarMediaId { override val text = "note-no-history" }

    data class Playlist(val playlistId: Long) : SongList { override val text = "playlist:$playlistId" }
    data class SmartPlaylist(val smartPlaylistId: Long) : SongList { override val text = "smart:$smartPlaylistId" }
    data class Mix(val index: Int) : SongList { override val text = "mix:$index" }
    data class Folder(val index: Int) : SongList { override val text = "folder:$index" }
    data class Artist(val index: Int) : SongList { override val text = "artist:$index" }

    /** A song found by search: plays on its own. */
    data object SearchResults : SongList { override val text = "search" }

    /** [songId] at [position] of [list]. */
    data class Song(val list: SongList, val position: Int, val songId: Long) : CarMediaId {
        override val text = "song:$songId@$position@${list.text}"
    }

    companion object {
        private val fixed = listOf(
            Root, RecentTab, PlaylistsTab, MixesTab, LibraryTab, ShuffleAll, Folders, Artists,
            Favourites, NoHistoryNote, SearchResults,
        ).associateBy { it.text }

        /** The id in [text], or null when it is not a car id (for example a plain song id). */
        fun parse(text: String): CarMediaId? {
            fixed[text]?.let { return it }
            val kind = text.substringBefore(':', missingDelimiterValue = "")
            val rest = text.substringAfter(':', missingDelimiterValue = "")
            return when (kind) {
                "playlist" -> rest.toLongOrNull()?.let(::Playlist)
                "smart" -> rest.toLongOrNull()?.let(::SmartPlaylist)
                "mix" -> rest.toIntOrNull()?.takeIf { it >= 0 }?.let(::Mix)
                "folder" -> rest.toIntOrNull()?.takeIf { it >= 0 }?.let(::Folder)
                "artist" -> rest.toIntOrNull()?.takeIf { it >= 0 }?.let(::Artist)
                "song" -> parseSong(rest)
                else -> null
            }
        }

        private fun parseSong(rest: String): Song? {
            val parts = rest.split('@', limit = 3)
            if (parts.size != 3) return null
            val songId = parts[0].toLongOrNull() ?: return null
            val position = parts[1].toIntOrNull()?.takeIf { it >= 0 } ?: return null
            val list = parse(parts[2]) as? SongList ?: return null
            return Song(list, position, songId)
        }
    }
}
