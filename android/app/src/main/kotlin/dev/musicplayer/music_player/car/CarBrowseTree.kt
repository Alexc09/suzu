package dev.musicplayer.music_player.car

import android.net.Uri
import android.os.Bundle
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.session.MediaConstants
import dev.musicplayer.music_player.extras.QueueList
import dev.musicplayer.music_player.playback.RecordedPlay
import kotlin.random.Random

/** Songs to queue with one call, and where to start. */
data class CarQueue(val songs: List<CarSong>, val startIndex: Int)

/**
 * The car's menu (design: tonal-android-extras.html › Android Auto). Short and shallow: the top
 * level is at most 4 tabs (Recently played, Playlists, Sound mixes when AI is on, Library), and
 * any song is at most 3 taps from the top. Search is the car's own button.
 *
 * Pure apart from building Media3 items, so the tree is tested without a car.
 */
class CarBrowseTree(
    private val library: CarLibrary,
    private val words: CarWords,
    private val artworkUriOf: (mediaStoreId: Long) -> Uri,
    /** Plays the playback service recorded that the app has not saved yet. */
    private val waitingPlays: List<RecordedPlay> = emptyList(),
) {
    private val recentSongIds: List<Long> by lazy { library.recentSongIdsWith(waitingPlays) }

    fun root(): MediaItem = node(CarMediaId.Root, title = "", extras = rootExtras())

    /** The content style for the whole tree, sent with the root (older cars read it there). */
    fun rootExtras(): Bundle = listStyle()

    /** The rows under [id], or null when [id] is not a list in this tree. */
    fun children(id: CarMediaId): List<MediaItem>? = when (id) {
        CarMediaId.Root -> tabs()
        CarMediaId.RecentTab -> recentRows()
        CarMediaId.PlaylistsTab -> playlistRows()
        CarMediaId.MixesTab -> if (hasMixesTab()) library.mixes.map(::mixRow) else null
        CarMediaId.LibraryTab -> listOf(shuffleAllRow(), foldersRow(), artistsRow())
        CarMediaId.Folders -> library.folders.map(::folderRow)
        CarMediaId.Artists -> library.artists.map(::artistRow)
        is CarMediaId.SongList -> songIdsOf(id)?.let { songRows(id, it) }
        else -> null
    }

    /** One row by its id (the car asks for this when it reconnects), or null. */
    fun item(id: CarMediaId): MediaItem? = when (id) {
        CarMediaId.Root -> root()
        CarMediaId.ShuffleAll -> shuffleAllRow()
        CarMediaId.Folders -> foldersRow()
        CarMediaId.Artists -> artistsRow()
        CarMediaId.Favourites -> favouritesRow()
        is CarMediaId.Playlist -> library.playlists.firstOrNull { it.id == id.playlistId }?.let(::playlistRow)
        is CarMediaId.SmartPlaylist -> smartPlaylist(id.smartPlaylistId)?.let(::smartPlaylistRow)
        is CarMediaId.Mix -> mix(id)?.let(::mixRow)
        is CarMediaId.Folder -> folder(id)?.let(::folderRow)
        is CarMediaId.Artist -> artist(id)?.let(::artistRow)
        is CarMediaId.Song -> library.song(id.songId)?.let { songRow(id, it) }
        else -> tabs().firstOrNull { it.mediaId == id.text }
    }

    /**
     * What tapping [id] plays: a list from its start, a song with the rest of its list after
     * it, or Shuffle all (plain random over the whole library).
     * Null when [id] plays nothing.
     */
    fun queueFor(id: CarMediaId, random: Random): CarQueue? = when (id) {
        CarMediaId.ShuffleAll -> library.songs.shuffled(random).takeIf { it.isNotEmpty() }?.let { CarQueue(it, 0) }
        is CarMediaId.Song -> songQueue(id)
        is CarMediaId.SongList -> songIdsOf(id)?.let(library::songsOf)?.takeIf { it.isNotEmpty() }?.let { CarQueue(it, 0) }
        else -> null
    }

    /** What a voice request plays, or null when nothing matched. */
    fun queueFor(match: VoiceMatch, random: Random): CarQueue? = when (match) {
        VoiceMatch.ShuffleAll -> queueFor(CarMediaId.ShuffleAll, random)
        is VoiceMatch.List -> queueFor(match.list, random)
        is VoiceMatch.Songs -> library.songsOf(match.songIds).takeIf { it.isNotEmpty() }?.let { CarQueue(it, 0) }
    }

    /**
     * The list that [queueFor] plays for [id], as the app's "Playing from" names it. Null for Shuffle all,
     * which is the whole library.
     */
    fun queueListOf(id: CarMediaId): QueueList? = when (id) {
        is CarMediaId.Song -> when {
            // A search row plays on its own, and the car does not say what was typed.
            id.list == CarMediaId.SearchResults -> QueueList("search")
            songIdsOf(id.list)?.contains(id.songId) == true -> queueListOf(id.list)
            // Its list is gone or lost the song, so it plays on its own.
            else -> QueueList("other", library.song(id.songId)?.title)
        }
        CarMediaId.RecentTab -> QueueList("recentlyPlayed")
        CarMediaId.Favourites -> QueueList("favourites")
        is CarMediaId.Playlist ->
            QueueList("playlist", library.playlists.firstOrNull { it.id == id.playlistId }?.name, id.playlistId)
        is CarMediaId.SmartPlaylist ->
            QueueList("smartPlaylist", library.smartPlaylists.firstOrNull { it.id == id.smartPlaylistId }?.name, id.smartPlaylistId)
        is CarMediaId.Mix -> mix(id).let { QueueList("mix", it?.name ?: it?.title, it?.id) }
        is CarMediaId.Folder -> QueueList("folder", folder(id)?.path)
        is CarMediaId.Artist -> QueueList("artist", artist(id)?.name)
        else -> null
    }

    /** As above, for the voice request [query]. */
    fun queueListOf(match: VoiceMatch, query: String): QueueList? = when (match) {
        VoiceMatch.ShuffleAll -> null
        is VoiceMatch.List -> queueListOf(match.list)
        is VoiceMatch.Songs -> QueueList("search", query.trim().ifEmpty { null })
    }

    /** Search rows, grouped as songs, artists and playlists (the car shows the group titles). */
    fun searchRows(results: CarSearchResults): List<MediaItem> {
        val songs = results.songs.mapIndexed { position, song ->
            songRow(CarMediaId.Song(CarMediaId.SearchResults, position, song.id), song, group = words.searchSongs)
        }
        val artists = results.artists.map { artistRow(it, group = words.searchArtists) }
        val favourites = if (results.hasFavourites) listOf(favouritesRow(group = words.searchPlaylists)) else emptyList()
        val playlists = results.playlists.map { playlistRow(it, group = words.searchPlaylists) }
        val smartPlaylists = results.smartPlaylists.map { smartPlaylistRow(it, group = words.searchPlaylists) }
        return songs + artists + favourites + playlists + smartPlaylists
    }

    private fun hasMixesTab() = library.isAiOn && library.mixes.isNotEmpty()

    private fun tabs(): List<MediaItem> = buildList {
        add(node(CarMediaId.RecentTab, words.recentlyPlayed))
        add(node(CarMediaId.PlaylistsTab, words.playlists))
        if (hasMixesTab()) add(node(CarMediaId.MixesTab, words.soundMixes))
        add(node(CarMediaId.LibraryTab, words.library))
    }

    private fun recentRows(): List<MediaItem> {
        if (recentSongIds.isNotEmpty()) return songRows(CarMediaId.RecentTab, recentSongIds)
        val note = if (library.isFromApp) words.noHistory else words.openAppFirst
        val noteRow = item(CarMediaId.NoHistoryNote, note, subtitle = null, isBrowsable = false, isPlayable = false)
        return if (library.songs.isEmpty()) listOf(noteRow) else listOf(noteRow, shuffleAllRow())
    }

    /** Favourites, then the smart playlists (only while AI is on), then the user's playlists. */
    private fun playlistRows(): List<MediaItem> =
        listOf(favouritesRow()) + library.shownSmartPlaylists.map(::smartPlaylistRow) + library.playlists.map(::playlistRow)

    private fun smartPlaylist(id: Long): CarPlaylist? = library.shownSmartPlaylists.firstOrNull { it.id == id }

    /** The mix with the title that the car shows; null when songs were grouped again and it is gone. */
    private fun mix(id: CarMediaId.Mix): CarMix? {
        val sameTitle = library.mixes.filter { it.mediaId.titleKey == id.titleKey }
        return sameTitle.firstOrNull { it.id == id.mixId } ?: sameTitle.firstOrNull()
    }

    private fun folder(id: CarMediaId.Folder): CarFolder? = library.folders.firstOrNull { it.mediaId == id }

    private fun artist(id: CarMediaId.Artist): CarArtist? = library.artists.firstOrNull { it.mediaId == id }

    private fun songIdsOf(list: CarMediaId.SongList): List<Long>? = when (list) {
        CarMediaId.RecentTab -> recentSongIds
        CarMediaId.Favourites -> library.favouriteSongIds
        is CarMediaId.Playlist -> library.playlists.firstOrNull { it.id == list.playlistId }?.songIds
        is CarMediaId.SmartPlaylist -> smartPlaylist(list.smartPlaylistId)?.songIds
        is CarMediaId.Mix -> if (library.isAiOn) mix(list)?.songIds else null
        is CarMediaId.Folder -> folder(list)?.songIds
        is CarMediaId.Artist -> artist(list)?.songIds
        CarMediaId.SearchResults -> null
    }

    /** The song's list from the song on; the list may have changed since the car showed it. */
    private fun songQueue(id: CarMediaId.Song): CarQueue? {
        val song = library.song(id.songId) ?: return null
        val listIds = songIdsOf(id.list) ?: return CarQueue(listOf(song), 0)
        val start = if (listIds.getOrNull(id.position) == id.songId) id.position else listIds.indexOf(id.songId)
        if (start < 0) return CarQueue(listOf(song), 0)
        // Songs that left the library since are dropped; the start moves with them.
        val songsBefore = library.songsOf(listIds.take(start)).size
        return CarQueue(library.songsOf(listIds), songsBefore)
    }

    private fun songRows(list: CarMediaId.SongList, songIds: List<Long>): List<MediaItem> =
        songIds.mapIndexedNotNull { position, songId ->
            library.song(songId)?.let { songRow(CarMediaId.Song(list, position, songId), it) }
        }

    private fun songRow(id: CarMediaId.Song, song: CarSong, group: String? = null): MediaItem {
        val metadata = MediaMetadata.Builder()
            .setTitle(song.title)
            .setArtist(song.artist.ifEmpty { words.unknownArtist })
            .setAlbumTitle(song.album)
            .setArtworkUri(artworkUriOf(song.mediaStoreId))
            .setIsBrowsable(false)
            .setIsPlayable(true)
            .setMediaType(MediaMetadata.MEDIA_TYPE_MUSIC)
            .setExtras(group?.let(::groupExtras))
            .build()
        return MediaItem.Builder().setMediaId(id.text).setMediaMetadata(metadata).build()
    }

    private fun shuffleAllRow() =
        item(CarMediaId.ShuffleAll, words.shuffleAll, words.songCount(library.songs.size), isBrowsable = false, isPlayable = true)

    private fun foldersRow() =
        item(CarMediaId.Folders, words.folders, words.folderCount(library.folders.size), isBrowsable = true, isPlayable = false)

    private fun artistsRow() =
        item(CarMediaId.Artists, words.artists, words.artistCount(library.artists.size), isBrowsable = true, isPlayable = false)

    private fun favouritesRow(group: String? = null) =
        item(CarMediaId.Favourites, words.favourites, words.favouritesSubtitle, isBrowsable = true, isPlayable = true, group = group)

    private fun playlistRow(playlist: CarPlaylist, group: String? = null) = item(
        CarMediaId.Playlist(playlist.id), playlist.name, words.songCount(library.songsOf(playlist.songIds).size),
        isBrowsable = true, isPlayable = true, group = group,
    )

    private fun smartPlaylistRow(playlist: CarPlaylist, group: String? = null) = item(
        CarMediaId.SmartPlaylist(playlist.id), playlist.name, words.smartPlaylistSubtitle,
        isBrowsable = true, isPlayable = true, group = group,
    )

    private fun mixRow(mix: CarMix) =
        item(mix.mediaId, mix.title, words.songCount(library.songsOf(mix.songIds).size), isBrowsable = false, isPlayable = true)

    private fun folderRow(folder: CarFolder): MediaItem {
        val name = if (folder.path.isEmpty()) words.folderRoot(folder.topFolder) else words.folderPath(folder.path)
        return item(folder.mediaId, name, words.songCount(folder.songIds.size), isBrowsable = true, isPlayable = false)
    }

    private fun artistRow(artist: CarArtist, group: String? = null) = item(
        artist.mediaId, artist.name.ifEmpty { words.unknownArtist }, words.songCount(artist.songIds.size),
        isBrowsable = true, isPlayable = false, group = group,
    )

    private fun node(id: CarMediaId, title: String, extras: Bundle? = null) =
        item(id, title, subtitle = null, isBrowsable = true, isPlayable = false, extras = extras)

    private fun item(
        id: CarMediaId,
        title: String,
        subtitle: String?,
        isBrowsable: Boolean,
        isPlayable: Boolean,
        group: String? = null,
        extras: Bundle? = group?.let(::groupExtras),
    ): MediaItem {
        val metadata = MediaMetadata.Builder()
            .setTitle(title)
            .setSubtitle(subtitle)
            .setIsBrowsable(isBrowsable)
            .setIsPlayable(isPlayable)
            .setMediaType(if (isBrowsable) MediaMetadata.MEDIA_TYPE_FOLDER_MIXED else MediaMetadata.MEDIA_TYPE_PLAYLIST)
            .setExtras(extras)
            .build()
        return MediaItem.Builder().setMediaId(id.text).setMediaMetadata(metadata).build()
    }

    /** Rows as a list, not a grid: titles are long and messy, and covers are often missing. */
    private fun listStyle() = Bundle().apply {
        putInt(MediaConstants.EXTRAS_KEY_CONTENT_STYLE_BROWSABLE, MediaConstants.EXTRAS_VALUE_CONTENT_STYLE_LIST_ITEM)
        putInt(MediaConstants.EXTRAS_KEY_CONTENT_STYLE_PLAYABLE, MediaConstants.EXTRAS_VALUE_CONTENT_STYLE_LIST_ITEM)
    }

    private fun groupExtras(title: String) = Bundle().apply {
        putString(MediaConstants.EXTRAS_KEY_CONTENT_STYLE_GROUP_TITLE, title)
    }
}
