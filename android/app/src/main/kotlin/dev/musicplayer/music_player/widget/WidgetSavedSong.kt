package dev.musicplayer.music_player.widget

import android.content.Context
import android.util.Log
import dev.musicplayer.music_player.car.CarLibrary
import dev.musicplayer.music_player.playback.SavedQueueStore
import dev.musicplayer.music_player.playback.SongsOnPhone
import dev.musicplayer.music_player.playback.songsLeft

/**
 * The song that Play on a widget goes on with after Android ended the app, paused at its place in
 * the saved queue. Its details come from the library snapshot, as for the queue itself.
 */
object WidgetSavedSong {
    /** Null when no queue is saved or none of its songs is left. Blocking. */
    fun read(context: Context, library: CarLibrary): PlayerSnapshot? {
        val saved = SavedQueueStore.inThisProcess(context).read { it }.get() ?: return null
        val onPhone = try {
            SongsOnPhone.read(context.contentResolver)
        } catch (e: RuntimeException) {
            // The user took the music permission back, or MediaStore is not ready. Play finds no song then either.
            Log.w(TAG, "The songs on the phone could not be read", e)
            return null
        }
        val left = saved.songsLeft(library, onPhone) ?: return null
        val song = left.songs[left.start]
        return PlayerSnapshot(
            songId = song.id,
            mediaStoreId = song.mediaStoreId,
            title = song.title,
            artist = song.artist,
            isPlaying = false,
            positionMs = left.positionMs ?: 0L,
            durationMs = song.durationMs,
        )
    }

    private const val TAG = "WidgetSavedSong"
}
