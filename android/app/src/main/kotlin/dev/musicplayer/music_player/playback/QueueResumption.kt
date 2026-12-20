package dev.musicplayer.music_player.playback

import android.content.ContentResolver
import android.provider.MediaStore
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.session.MediaSession.MediaItemsWithStartPosition
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture
import dev.musicplayer.music_player.car.CarLibrary
import dev.musicplayer.music_player.car.CarSong
import java.util.concurrent.Executor

/**
 * Brings the [SavedQueue] back for a Play that finds no queue, because Android ended the app in the
 * meantime. The songs' details come from the library snapshot the car uses, as Flutter does not run
 * then. Songs that are gone or in the trash are left out.
 */
class QueueResumption(
    private val store: SavedQueueStore,
    private val library: () -> CarLibrary,
    /** The MediaStore ids of the songs on the phone now. */
    private val presentSongs: () -> Set<Long>,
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
        val library = library()
        val present = presentSongs()
        val songs = saved.songIds.map { songId ->
            library.song(songId)?.takeIf { it.mediaStoreId in present }
        }
        val items = songs.filterNotNull().map(itemOf)
        check(items.isNotEmpty()) { "None of the ${songs.size} saved songs is left" }
        // With the current song gone, the next one starts from its beginning.
        val isCurrentLeft = songs[saved.currentIndex] != null
        val keptBefore = songs.take(saved.currentIndex).count { it != null }
        val start = keptBefore.coerceAtMost(items.lastIndex)
        val positionMs = if (isCurrentLeft) saved.positionMs else C.TIME_UNSET
        return Found(MediaItemsWithStartPosition(items, start, positionMs), saved.repeatMode)
    }

    companion object {
        /** MediaStore leaves songs in the trash out by itself. */
        fun songsOnPhone(resolver: ContentResolver): Set<Long> = buildSet {
            val id = arrayOf(MediaStore.Audio.Media._ID)
            val songs = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
            resolver.query(songs, id, null, null, null)?.use { rows ->
                while (rows.moveToNext()) add(rows.getLong(0))
            }
        }
    }
}
