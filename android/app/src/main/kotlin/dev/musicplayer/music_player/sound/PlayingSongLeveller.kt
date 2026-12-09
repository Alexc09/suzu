package dev.musicplayer.music_player.sound

import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Metadata
import androidx.media3.common.Player
import androidx.media3.common.Tracks

/**
 * The backup way of telling the sound processor which song plays: when the player moves to a new
 * song or its tracks change, it reads the song id and the selected audio track's tags. The main
 * way is the stream start ([SongLoudnessTracker]), which is exact to the sample; this one covers
 * a stream start that did not name its song.
 */
class PlayingSongLeveller(
    private val player: Player,
    private val processor: SoundAudioProcessor,
    private val lookup: SongLoudnessLookup,
    private val bpmOf: (songId: Long) -> Double?,
) : Player.Listener {
    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) = levelPlayingSong()

    override fun onTracksChanged(tracks: Tracks) = levelPlayingSong()

    private fun levelPlayingSong() {
        val songId = player.currentMediaItem?.mediaId?.toLongOrNull() ?: return
        val tagGainDb = ReplayGainTags.trackGainDb(selectedAudioMetadata(player.currentTracks))
        processor.onSongPlaying(StreamSong(songId, lookup.loudnessOf(songId, tagGainDb), bpmOf(songId)))
    }

    private fun selectedAudioMetadata(tracks: Tracks): Metadata? {
        for (group in tracks.groups) {
            if (group.type != C.TRACK_TYPE_AUDIO) continue
            for (index in 0 until group.length) {
                if (group.isTrackSelected(index)) return group.getTrackFormat(index).metadata
            }
        }
        return null
    }
}
