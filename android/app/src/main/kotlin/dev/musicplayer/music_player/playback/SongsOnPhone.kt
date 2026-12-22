package dev.musicplayer.music_player.playback

import android.content.ContentResolver
import dev.musicplayer.music_player.car.CarSong
import dev.musicplayer.music_player.library.MediaStoreScanner

/**
 * The songs on the phone now, for a queue the service makes from the app's last library list.
 * Android can give files new ids while the app is closed, and an old id can then be another song's
 * file. So a song counts as there only when its id still leads to the same path; one that got a new
 * id is there again after the app's next scan.
 */
class SongsOnPhone(private val pathByMediaStoreId: Map<Long, String>) {
    fun has(song: CarSong): Boolean {
        val path = pathByMediaStoreId[song.mediaStoreId] ?: return false
        // A list saved by an older version of the app has no paths.
        return song.path == null || song.path == path
    }

    companion object {
        /** Blocking. MediaStore leaves songs in the trash out by itself. */
        fun read(resolver: ContentResolver) = SongsOnPhone(MediaStoreScanner(resolver).songPaths())
    }
}
