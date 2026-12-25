package dev.musicplayer.music_player.playback

import android.os.SystemClock
import android.util.Log
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.session.MediaLibraryService.MediaLibrarySession
import dev.musicplayer.music_player.sound.FalseFloatException
import dev.musicplayer.music_player.sound.HiResAudioRenderer
import dev.musicplayer.music_player.sound.PlaybackUnfrozenException

/**
 * What happens when the player stops with an error: the song goes on from the same place, its new
 * file is opened, or it is skipped and the app tells the user ([PlaybackFailures]). The rules are
 * [FailedSongRule] and [SecondFreezeRule]. A listener of [exoPlayer]; the answers go through the
 * session's player. Runs on the main thread.
 */
class PlaybackErrors(
    private val exoPlayer: ExoPlayer,
    private val session: () -> MediaLibrarySession?,
    private val fileStamps: SongFileStamps,
    private val placeInNewFile: PlaceInNewFile,
    /** Logs where the playback thread is now, with the reason. */
    private val logStack: (reason: String) -> Unit,
) : Player.Listener {
    private val failedSongRule = FailedSongRule(SystemClock::elapsedRealtime)

    /** A second freeze soon after the first in the same play of a song skips it like a failed song. */
    private val secondFreezeRule = SecondFreezeRule(SystemClock::elapsedRealtime)

    /** The player's speed and pitch, for the watchdog's thread (the player is the main thread's). */
    @Volatile
    var playerParameters: PlaybackParameters = exoPlayer.playbackParameters
        private set

    override fun onPlayerError(error: PlaybackException) {
        val player = session()?.player ?: return
        if (error.errorCode == PlaybackException.ERROR_CODE_TIMEOUT) {
            logStack("Media3 says the player is stuck: ${error.cause?.message}")
        }
        val causes = generateSequence(error.cause, Throwable::cause)
        if (causes.any { it is PlaybackUnfrozenException }) {
            onUnfrozen(player, error)
        } else if (causes.any { it is FalseFloatException }) {
            onFalseFloat(player, error)
        } else if (hasFileChanged(player) && failedSongRule.mayOpenNewFile()) {
            Log.w(TAG, "The song's file is another one now; opening it after ${error.errorCodeName}", error)
            placeInNewFile.openAgain()
        } else if (failedSongRule.mayTryAgain(error.errorCode)) {
            Log.w(TAG, "Opening the song again at ${player.currentPosition} ms after ${error.errorCodeName}", error)
            playOnFromSamePlace(player)
        } else {
            onSongFailed(player, error)
        }
    }

    override fun onPlaybackParametersChanged(playbackParameters: PlaybackParameters) {
        playerParameters = playbackParameters
    }

    override fun onIsPlayingChanged(isPlaying: Boolean) {
        secondFreezeRule.onIsPlayingChanged(isPlaying)
        failedSongRule.onIsPlayingChanged(isPlaying)
    }

    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
        secondFreezeRule.onSongStarted()
        failedSongRule.onSongStarted(reason)
    }

    /**
     * A song could not be played: log what is needed to find out why, move on to the next song
     * (the player stops in its error state otherwise, with nothing said), and tell Flutter, which
     * says so in plain words. A paused player stays paused, as `prepare` keeps play or pause.
     */
    private fun onSongFailed(player: Player, error: PlaybackException) {
        val failedIndex = player.currentMediaItemIndex
        val songId = player.currentMediaItem?.mediaId?.toLongOrNull()
        // The player has cleared its audioFormat by now. None: the song's file could not be read at all.
        val format = exoPlayer.currentTracks.groups
            .firstOrNull { it.type == C.TRACK_TYPE_AUDIO && it.isSelected }
            ?.getTrackFormat(0)
        Log.e(
            TAG,
            "Song $songId could not be played (${error.errorCodeName}) at ${player.currentPosition} of " +
                "${player.duration} ms, item ${failedIndex + 1} of ${player.mediaItemCount}, " +
                "${format?.sampleMimeType} ${format?.sampleRate} Hz ${format?.channelCount} ch, " +
                "speed ${player.playbackParameters.speed}, pitch ${player.playbackParameters.pitch}",
            error,
        )
        val next = failedSongRule.nextIndex(
            failedIndex,
            player.mediaItemCount,
            isRepeatAll = player.repeatMode == Player.REPEAT_MODE_ALL,
        )
        if (next != null) {
            player.seekTo(next, 0)
            player.prepare()
        }
        if (songId != null) PlaybackFailures.inThisProcess.report(SongFailure(songId, isSkipped = next != null))
    }

    /**
     * The watchdog broke a frozen playback thread ([PlaybackWatchdog]): the player failed with
     * [PlaybackUnfrozenException] and kept the position where the sound stopped. Go on from there,
     * playing or paused as before, with the same queue and settings. A second freeze in the same play
     * of a song skips it instead, so a song that always freezes can't loop.
     */
    private fun onUnfrozen(player: Player, error: PlaybackException) {
        val songId = player.currentMediaItem?.mediaId?.toLongOrNull()
        if (secondFreezeRule.isSecondFreeze(songId)) {
            onSongFailed(player, error)
            return
        }
        Log.w(TAG, "Going on with song $songId at ${player.currentPosition} ms after the playback thread was unfrozen")
        playOnFromSamePlace(player)
    }

    /**
     * A decoder sent false float sound before it was heard ([HiResAudioRenderer]): it now gets
     * 16-bit, so the song goes on from where it was, playing or paused as before.
     */
    private fun onFalseFloat(player: Player, error: PlaybackException) {
        Log.w(TAG, "Going on at ${player.currentPosition} ms with 16-bit decoding", error)
        playOnFromSamePlace(player)
    }

    private fun hasFileChanged(player: Player): Boolean {
        val address = player.currentMediaItem?.localConfiguration?.uri ?: return false
        return fileStamps.hasChanged(address)
    }

    /** Opens the current song's file, decoder and output again. Play or pause, the queue and the settings stay. */
    private fun playOnFromSamePlace(player: Player) {
        player.seekTo(player.currentMediaItemIndex, player.currentPosition)
        player.prepare()
    }

    private companion object {
        /** The service's tag, so its lines stay together in the phone's log. */
        const val TAG = "PlaybackService"
    }
}
