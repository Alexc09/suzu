package dev.musicplayer.music_player.playback

import android.content.ContentUris.withAppendedId
import android.content.Context
import android.provider.MediaStore
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.car.CarSong

/** A queue item made from the library snapshot, for a queue the service sets up without Flutter. */
object LibrarySongItem {
    fun of(context: Context, song: CarSong): MediaItem = MediaItem.Builder()
        .setMediaId(song.id.toString())
        .setUri(withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, song.mediaStoreId))
        .setMediaMetadata(
            MediaMetadata.Builder()
                .setTitle(song.title)
                .setArtist(song.artist.ifEmpty { context.getString(R.string.unknown_artist) })
                .setAlbumTitle(song.album)
                .setArtworkUri(SongArtwork.uriOf(song.mediaStoreId))
                .build(),
        )
        .build()
}
