package dev.musicplayer.music_player.car

import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.util.UnstableApi
import androidx.media3.session.LibraryResult
import androidx.media3.session.MediaLibraryService.LibraryParams
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSession.MediaItemsWithStartPosition
import com.google.common.collect.ImmutableList
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import com.google.common.util.concurrent.ListeningExecutorService
import dev.musicplayer.music_player.playback.RecordedPlay
import dev.musicplayer.music_player.playback.SongsOnPhone
import dev.musicplayer.music_player.extras.QueueList
import dev.musicplayer.music_player.extras.QueueReplacements
import java.util.concurrent.Executor
import kotlin.random.Random

/**
 * The Media3 library calls for Android Auto (and any trusted browser): the browse tree, search,
 * and turning a tapped row or a voice request into one queue. The snapshot file and the play
 * inbox are read on [background]; search results are announced on [mainThread].
 */
class CarLibrarySession(
    private val store: CarLibraryStore,
    private val words: CarWords,
    private val waitingPlays: () -> List<RecordedPlay>,
    private val artworkUriOf: (mediaStoreId: Long) -> Uri,
    private val songsOnPhone: () -> SongsOnPhone,
    private val background: ListeningExecutorService,
    private val mainThread: Executor,
    private val random: Random = Random.Default,
    /** Told of every queue started here and the list it is from, so the app shows it. */
    private val replacements: QueueReplacements = QueueReplacements.inThisProcess,
) {
    fun onGetLibraryRoot(): ListenableFuture<LibraryResult<MediaItem>> =
        background.submit<LibraryResult<MediaItem>> {
            val tree = tree()
            LibraryResult.ofItem(tree.root(), LibraryParams.Builder().setExtras(tree.rootExtras()).build())
        }

    fun onGetChildren(parentId: String, page: Int, pageSize: Int): ListenableFuture<LibraryResult<ImmutableList<MediaItem>>> =
        background.submit<LibraryResult<ImmutableList<MediaItem>>> {
            val children = rowsOf(tree(), parentId)
            loadedVersions.getOrPut(parentId, ::mutableSetOf) += fingerprint(children)
            if (children == null) {
                LibraryResult.ofError(LibraryResult.RESULT_ERROR_BAD_VALUE)
            } else {
                LibraryResult.ofItemList(pageOf(children, page, pageSize), null)
            }
        }

    /**
     * Per list a car opened, the [fingerprint] of each version it loaded since the last check: two when
     * the library changed between two pages. Only used on [background], one job at a time.
     */
    private val loadedVersions = mutableMapOf<String, MutableSet<Int>>()

    /** A car shows the list [parentId] and wants to hear of its changes. */
    fun onSubscribe(parentId: String) {
        background.execute { loadedVersions.getOrPut(parentId, ::mutableSetOf) }
    }

    /**
     * The library changed: the cars load the lists they have open again, but only those that show
     * something else now. Every played song changes the library, and a reload can lose the driver's place.
     * A check that fails leaves the versions as they are, so the next one finds the change.
     */
    @OptIn(UnstableApi::class) // getSubscribedControllers
    fun reloadChangedLists(session: MediaLibrarySession) {
        background.submit {
            loadedVersions.keys.retainAll { session.getSubscribedControllers(it).isNotEmpty() }
            val tree = tree()
            loadedVersions.forEach { (parentId, versions) ->
                val now = fingerprint(rowsOf(tree, parentId))
                if (versions != setOf(now)) {
                    versions.clear()
                    versions += now
                    // The new count is not told; the car asks for the rows again anyway.
                    mainThread.execute { session.notifyChildrenChanged(parentId, Int.MAX_VALUE, null) }
                }
            }
        }
    }

    private fun rowsOf(tree: CarBrowseTree, parentId: String) = CarMediaId.parse(parentId)?.let(tree::children)

    /** Of all that the rows show: ids, titles, subtitles, covers and their order. */
    private fun fingerprint(rows: List<MediaItem>?): Int = rows.hashCode()

    fun onGetItem(mediaId: String): ListenableFuture<LibraryResult<MediaItem>> =
        background.submit<LibraryResult<MediaItem>> {
            CarMediaId.parse(mediaId)?.let(tree()::item)?.let { LibraryResult.ofItem(it, null) }
                ?: LibraryResult.ofError(LibraryResult.RESULT_ERROR_BAD_VALUE)
        }

    /** Counts the results, tells the car they are ready, and lets it page through them. */
    fun onSearch(
        session: MediaLibrarySession,
        browser: MediaSession.ControllerInfo,
        query: String,
        params: LibraryParams?,
    ): ListenableFuture<LibraryResult<Void>> {
        val count = background.submit<Int> { searchRows(query).size }
        return Futures.transform(count, { found ->
            session.notifySearchResultChanged(browser, query, found, params)
            LibraryResult.ofVoid()
        }, mainThread)
    }

    fun onGetSearchResult(query: String, page: Int, pageSize: Int): ListenableFuture<LibraryResult<ImmutableList<MediaItem>>> =
        background.submit<LibraryResult<ImmutableList<MediaItem>>> {
            LibraryResult.ofItemList(pageOf(searchRows(query), page, pageSize), null)
        }

    /**
     * The queue for a car request: a tapped row (one item with a car media id) or a voice
     * request (one item with a search query). Null when [mediaItems] is not a car request; a
     * failed future when it is one that plays nothing (the car says it couldn't play it).
     * The returned items carry our song ids, like the app's own queue items.
     */
    fun queueFor(mediaItems: List<MediaItem>): ListenableFuture<MediaItemsWithStartPosition>? {
        val item = mediaItems.singleOrNull() ?: return null
        val searchQuery = item.requestMetadata.searchQuery
        val carId = CarMediaId.parse(item.mediaId)
        if (searchQuery == null && carId == null) return null
        return background.submit<MediaItemsWithStartPosition> {
            val tree = tree()
            val list: QueueList?
            val queue = if (searchQuery != null) {
                val match = CarSearch(store.current(), words.favourites)
                    .resolve(voiceRequestOf(searchQuery, item.requestMetadata.extras))
                list = match?.let { tree.queueListOf(it, searchQuery) }
                match?.let { tree.queueFor(it, random) }
            } else {
                list = tree.queueListOf(requireNotNull(carId))
                tree.queueFor(carId, random)
            }
            val present = queue?.let { onPhone(it, songsOnPhone()) }
            present ?: throw IllegalArgumentException("Nothing to play for ${searchQuery?.let { "a voice request" } ?: item.mediaId}")
            val source = if (list == null) QueueReplacements.CAR_SHUFFLE_ALL else QueueReplacements.CAR_LIST
            replacements.report(present.songs.map { it.id }, source, list)
            MediaItemsWithStartPosition(present.songs.map(::queueItemOf), present.startIndex, C.TIME_UNSET)
        }
    }

    /** Without the songs that are not there now; the next song starts when the one asked for is not. */
    private fun onPhone(queue: CarQueue, onPhone: SongsOnPhone): CarQueue? {
        val songs = queue.songs.filter(onPhone::has)
        if (songs.isEmpty()) return null
        val before = queue.songs.take(queue.startIndex).count(onPhone::has)
        return CarQueue(songs, before.coerceAtMost(songs.lastIndex))
    }

    private fun tree() = CarBrowseTree(store.current(), words, artworkUriOf, waitingPlays())

    private fun searchRows(query: String): List<MediaItem> {
        val library = store.current()
        return CarBrowseTree(library, words, artworkUriOf).searchRows(CarSearch(library, words.favourites).search(query))
    }

    /** A queue item as the app's own bridge makes it; the session callback adds the URI. */
    private fun queueItemOf(song: CarSong): MediaItem = MediaItem.Builder()
        .setMediaId(song.id.toString())
        .setMediaMetadata(
            MediaMetadata.Builder()
                .setTitle(song.title)
                .setArtist(song.artist.ifEmpty { words.unknownArtist })
                .setAlbumTitle(song.album)
                .setIsBrowsable(false)
                .setIsPlayable(true)
                .build(),
        )
        .build()

    private fun <T> pageOf(items: List<T>, page: Int, pageSize: Int): ImmutableList<T> {
        if (page < 0 || pageSize <= 0) return ImmutableList.copyOf(items)
        val from = page.toLong() * pageSize
        if (from >= items.size) return ImmutableList.of()
        val to = minOf(items.size.toLong(), from + pageSize).toInt()
        return ImmutableList.copyOf(items.subList(from.toInt(), to))
    }

    companion object {
        /** Android's voice search extras (MediaStore.EXTRA_MEDIA_*) as a [VoiceRequest]. */
        fun voiceRequestOf(query: String, extras: Bundle?): VoiceRequest {
            @Suppress("DEPRECATION") // EXTRA_MEDIA_FOCUS is what the car still sends.
            val focus = when (extras?.getString(MediaStore.EXTRA_MEDIA_FOCUS)) {
                MediaStore.Audio.Artists.ENTRY_CONTENT_TYPE -> VoiceRequest.Focus.ARTIST
                MediaStore.Audio.Playlists.ENTRY_CONTENT_TYPE -> VoiceRequest.Focus.PLAYLIST
                MediaStore.Audio.Media.ENTRY_CONTENT_TYPE -> VoiceRequest.Focus.SONG
                else -> VoiceRequest.Focus.ANY
            }
            return VoiceRequest(
                query = query,
                focus = focus,
                artist = extras?.getString(MediaStore.EXTRA_MEDIA_ARTIST)?.takeIf { it.isNotBlank() },
                playlist = extras?.getString(MediaStore.EXTRA_MEDIA_PLAYLIST)?.takeIf { it.isNotBlank() },
                title = extras?.getString(MediaStore.EXTRA_MEDIA_TITLE)?.takeIf { it.isNotBlank() },
            )
        }
    }
}
