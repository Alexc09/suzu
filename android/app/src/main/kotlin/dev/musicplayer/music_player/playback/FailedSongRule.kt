package dev.musicplayer.music_player.playback

import androidx.media3.common.PlaybackException
import androidx.media3.common.Player

/**
 * What to do when a song fails: an error of a decoder or an audio output opens the song again at the
 * same place ([mayTryAgain]), and so does any error once its file is another one than the player opened
 * ([mayOpenNewFile]). There is one such try in each play of a song, and a new one after a minute of
 * good playing ([TryAfterGoodPlaying]); with no try left it is skipped ([nextIndex]).
 * Counts the skipped songs in a row, so a queue of broken files stops once each was tried.
 */
class FailedSongRule(nowMs: () -> Long) {
    /** One try for both reasons together, so a broken song never goes round. */
    private val oneTry = TryAfterGoodPlaying(nowMs)
    private var skippedInARow = 0

    /** The next change of song is the skip that [nextIndex] asked for, not the user's. */
    private var isSkipping = false

    /** True while there is a try, for an error that a new decoder or output can mend. */
    fun mayTryAgain(errorCode: Int): Boolean = errorCode in MENDED_BY_OPENING_AGAIN && oneTry.take()

    /** True while there is a try, for a song whose file was changed since the player opened it. */
    fun mayOpenNewFile(): Boolean = oneTry.take()

    fun onIsPlayingChanged(isPlaying: Boolean) = oneTry.onIsPlayingChanged(isPlaying)

    /** The index to go on with after the song at [failedIndex], or null to stop there. */
    fun nextIndex(failedIndex: Int, songCount: Int, isRepeatAll: Boolean): Int? {
        skippedInARow++
        val next = SkipAfterFailure.nextIndex(failedIndex, songCount, isRepeatAll, skippedInARow)
        isSkipping = next != null
        // Stopped: when the user presses Play, everything gets its tries again.
        if (next == null) startOver()
        return next
    }

    /**
     * The player moved to a song, for one of Media3's transition reasons. A song that only starts to
     * play does not end the row of failures: a broken one does that too, for a moment. One that played
     * to its end does, and so does one that the user picked.
     */
    fun onSongStarted(reason: Int) {
        val isOwnSkip = isSkipping && reason == Player.MEDIA_ITEM_TRANSITION_REASON_SEEK
        isSkipping = false
        if (isOwnSkip) oneTry.giveBack() else startOver()
    }

    private fun startOver() {
        oneTry.giveBack()
        skippedInARow = 0
    }

    private companion object {
        /**
         * Errors of Android's decoder or audio output, which a new one often does not have. Not the
         * errors of the file (missing, unreadable, a kind the phone can't play): those stay the same.
         */
        val MENDED_BY_OPENING_AGAIN = setOf(
            PlaybackException.ERROR_CODE_DECODER_INIT_FAILED,
            PlaybackException.ERROR_CODE_DECODING_FAILED,
            PlaybackException.ERROR_CODE_DECODING_RESOURCES_RECLAIMED,
            PlaybackException.ERROR_CODE_AUDIO_TRACK_INIT_FAILED,
            PlaybackException.ERROR_CODE_AUDIO_TRACK_WRITE_FAILED,
        )
    }
}
