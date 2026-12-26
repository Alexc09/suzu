package dev.musicplayer.music_player.playback

import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.session.MediaSession.MediaItemsWithStartPosition
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import dev.musicplayer.music_player.car.CarLibrary
import dev.musicplayer.music_player.car.CarSong
import java.util.concurrent.Executor

/** What is left of a [SavedQueue]: [songs] from [start] on; [positionMs] is null for that song's beginning. */
class SavedSongs(val songs: List<CarSong>, val start: Int, val positionMs: Long?)

/**
 * The songs of this queue that are still in the [library] and on the phone; null when none is. With
 * the current song gone, the next one starts from its beginning.
 */
fun SavedQueue.songsLeft(library: CarLibrary, onPhone: SongsOnPhone): SavedSongs? {
    val songs = songIds.map { songId -> library.song(songId)?.takeIf(onPhone::has) }
    val left = songs.filterNotNull()
    if (left.isEmpty()) return null
    val keptBefore = songs.take(currentIndex).count { it != null }
    return SavedSongs(
        left,
        start = keptBefore.coerceAtMost(left.lastIndex),
        positionMs = positionMs.takeIf { songs[currentIndex] != null },
    )
}

/**
 * Brings the [SavedQueue] back for a Play that finds no queue, because Android ended the app in the
 * meantime. The songs' details come from the library snapshot the car uses, as Flutter does not run
 * then. Songs that are gone, in the trash or not at their old address are left out ([SongsOnPhone]).
 */
class QueueResumption(
    private val store: SavedQueueStore,
    private val library: () -> CarLibrary,
    private val songsOnPhone: () -> SongsOnPhone,
    private val itemOf: (CarSong) -> MediaItem,
    private val mainThread: Executor,
) {
    private class Found(val queue: MediaItemsWithStartPosition, val repeatMode: Int)

    /**
     * The queue to play; fails when nothing is left of it. [onFound] runs on the main thread right
     * before that, and refuses by throwing.
     */
    fun resume(onFound: (repeatMode: Int) -> Unit): ListenableFuture<MediaItemsWithStartPosition> =
        Futures.transform(store.read(::find), { found ->
            onFound(found.repeatMode)
            found.queue
        }, mainThread)

    private fun find(saved: SavedQueue?): Found {
        checkNotNull(saved) { "No queue is saved" }
        val left = checkNotNull(saved.songsLeft(library(), songsOnPhone())) {
            "None of the ${saved.songIds.size} saved songs is left"
        }
        val queue = MediaItemsWithStartPosition(left.songs.map(itemOf), left.start, left.positionMs ?: C.TIME_UNSET)
        store.beginTry()
        return Found(queue, saved.repeatMode)
    }
}
