package dev.musicplayer.music_player.playback

import android.net.Uri
import androidx.media3.common.MediaMetadata

/** What the app's own widgets show of a song whose details the media session hides. */
data class OwnSongDetails(val title: String, val artist: String)

/**
 * The details of a song that the media session must not name (openfile/OpenedFiles.hidesDetailsOf).
 * Media3 fills every detail an item leaves open from the tags in the file itself, so each one that
 * can come from tags is given here, empty.
 */
object HiddenSongDetails {
    fun metadata(title: String): MediaMetadata = MediaMetadata.Builder()
        .setTitle(title)
        .setArtist("")
        .setAlbumTitle("")
        .setAlbumArtist("")
        .setDisplayTitle(title)
        .setSubtitle("")
        .setDescription("")
        .setWriter("")
        .setComposer("")
        .setConductor("")
        .setGenre("")
        .setCompilation("")
        .setStation("")
        .setDiscSubtitle("")
        .setTrackNumber(0)
        .setTotalTrackCount(0)
        .setDiscNumber(0)
        .setTotalDiscCount(0)
        .setRecordingYear(0)
        .setRecordingMonth(0)
        .setRecordingDay(0)
        .setReleaseYear(0)
        .setReleaseMonth(0)
        .setReleaseDay(0)
        // An address of nothing: with none at all, Media3 would take the cover from the file.
        .setArtworkUri(Uri.EMPTY)
        .setIsPlayable(true)
        .setIsBrowsable(false)
        .build()
}
