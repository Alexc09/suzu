package dev.musicplayer.music_player.widget

import dev.musicplayer.music_player.extras.ExtrasFromApp
import dev.musicplayer.music_player.openfile.OpenedFiles

/** The player as the playback service sees it, for the widgets. */
data class PlayerSnapshot(
    /** Our song id of the current queue item; null with an empty queue. */
    val songId: Long?,
    val mediaStoreId: Long?,
    val title: String,
    val artist: String,
    val isPlaying: Boolean,
    val positionMs: Long,
    val durationMs: Long,
)

/** What the two home-screen widgets show (design tonal-android-extras.html › ax-widgets). */
sealed interface PlayerWidgetState {
    /** A song is loaded: cover, title, artist, progress and the buttons. */
    data class Song(
        val songId: Long,
        val mediaStoreId: Long?,
        val title: String,
        val artist: String,
        val isPlaying: Boolean,
        /** 0–[PROGRESS_MAX], for the 4×2's bar. */
        val progress: Int,
        /** The heart is filled: the song is in Favourites. */
        val isFavourite: Boolean,
        /** The app is running, so a tap on the heart can change Favourites; else it opens the app. */
        val canLike: Boolean,
    ) : PlayerWidgetState

    /** Nothing played yet: "Shuffle all" with the library's song count; a tap starts it. */
    data class NothingPlayed(val songCount: Int) : PlayerWidgetState

    companion object {
        const val PROGRESS_MAX = 1000

        /**
         * The state for [player] (null when there is no song to play or go on with), with the
         * heart from [fromApp] when it is about this song, else from the [favouriteSongIds] that the
         * app saved before it ended, and [songCount] songs for Shuffle all.
         * [isAppConnected]: Flutter runs and can carry out a Like.
         */
        fun of(
            player: PlayerSnapshot?,
            fromApp: ExtrasFromApp?,
            isAppConnected: Boolean,
            songCount: Int,
            favouriteSongIds: List<Long> = emptyList(),
        ): PlayerWidgetState {
            val songId = player?.songId ?: return NothingPlayed(songCount)
            val progress = if (player.durationMs > 0) {
                (player.positionMs.coerceIn(0, player.durationMs) * PROGRESS_MAX / player.durationMs).toInt()
            } else {
                0
            }
            return Song(
                songId = songId,
                mediaStoreId = player.mediaStoreId,
                title = player.title,
                artist = player.artist,
                isPlaying = player.isPlaying,
                progress = progress,
                isFavourite = fromApp?.takeIf { it.songId == songId }?.isFavourite ?: (songId in favouriteSongIds),
                // A file opened from another app can't be a Favourite.
                canLike = isAppConnected && !OpenedFiles.isOpenedFile(songId),
            )
        }
    }
}
