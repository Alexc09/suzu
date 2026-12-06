package dev.musicplayer.music_player.car

import android.content.Context
import dev.musicplayer.music_player.R

/** The words the car shows for the browse tree (res/values/strings.xml, `car_`). */
interface CarWords {
    val recentlyPlayed: String
    val playlists: String
    val soundMixes: String
    val library: String
    val shuffleAll: String
    val folders: String
    val artists: String
    val favourites: String
    val favouritesSubtitle: String
    val smartPlaylistSubtitle: String
    val unknownArtist: String
    val noHistory: String
    val openAppFirst: String
    val searchSongs: String
    val searchArtists: String
    val searchPlaylists: String
    fun songCount(count: Int): String
    fun folderCount(count: Int): String
    fun artistCount(count: Int): String
    fun folderRoot(topFolder: String): String

    /** "Anime/OST" → "Anime › OST". */
    fun folderPath(path: String): String
}

/** Read when used, so the language follows the phone and nothing is read before the car asks. */
class ResourceCarWords(context: Context) : CarWords {
    private val resources = context.applicationContext.resources
    private fun text(id: Int) = resources.getString(id)

    override val recentlyPlayed get() = text(R.string.car_recently_played)
    override val playlists get() = text(R.string.car_playlists)
    override val soundMixes get() = text(R.string.car_sound_mixes)
    override val library get() = text(R.string.car_library)
    override val shuffleAll get() = text(R.string.car_shuffle_all)
    override val folders get() = text(R.string.car_folders)
    override val artists get() = text(R.string.car_artists)
    override val favourites get() = text(R.string.car_favourites)
    override val favouritesSubtitle get() = text(R.string.car_favourites_subtitle)
    override val smartPlaylistSubtitle get() = text(R.string.car_smart_playlist_subtitle)
    override val unknownArtist get() = text(R.string.car_unknown_artist)
    override val noHistory get() = text(R.string.car_no_history)
    override val openAppFirst get() = text(R.string.car_open_app_first)
    override val searchSongs get() = text(R.string.car_search_songs)
    override val searchArtists get() = text(R.string.car_search_artists)
    override val searchPlaylists get() = text(R.string.car_search_playlists)

    override fun songCount(count: Int) = resources.getQuantityString(R.plurals.car_song_count, count, count)
    override fun folderCount(count: Int) = resources.getQuantityString(R.plurals.car_folder_count, count, count)
    override fun artistCount(count: Int) = resources.getQuantityString(R.plurals.car_artist_count, count, count)
    override fun folderRoot(topFolder: String) = resources.getString(R.string.car_folder_root, topFolder)
    override fun folderPath(path: String) =
        path.split('/').filter { it.isNotEmpty() }.joinToString(resources.getString(R.string.car_folder_separator))
}
