package dev.musicplayer.music_player.playback

import java.util.concurrent.ConcurrentHashMap

/**
 * The songs this app itself has queued: our song id → MediaStore audio id. The session plays
 * only these, so another app can't make the player open a URI of its choosing.
 *
 * The bridge fills it with the ids the MediaStore scanner reported to Flutter, right before
 * it sends a queue. Both the bridge and [PlaybackService] run in this app's process, so a
 * process-wide instance ([inThisProcess]) is the one place they can share it.
 */
class KnownSongs {
    private val mediaStoreIdBySongId = ConcurrentHashMap<Long, Long>()

    fun remember(songId: Long, mediaStoreId: Long) {
        require(songId > 0 && mediaStoreId > 0) {
            "Song $songId has MediaStore id $mediaStoreId; both must be positive"
        }
        mediaStoreIdBySongId[songId] = mediaStoreId
    }

    fun mediaStoreIdOf(songId: Long): Long? = mediaStoreIdBySongId[songId]

    companion object {
        val inThisProcess = KnownSongs()
    }
}
