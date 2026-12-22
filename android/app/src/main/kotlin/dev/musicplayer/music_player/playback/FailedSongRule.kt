package dev.musicplayer.music_player.playback

import androidx.media3.common.PlaybackException
import androidx.media3.common.Player

/**
 * What to do when a song fails: the first error of a decoder or an audio output in a play of the song
 * opens it again at the same place ([mayTryAgain]), and so does any error once its file is another one
 * than the player opened ([mayOpenNewFile]); after a second error it is skipped ([nextIndex]).
 * Counts the skipped songs in a row, so a queue of broken files stops once each was tried.
 */
class FailedSongRule {
    private var isTriedAgain = false
    private var skippedInARow = 0

    /** The next change of song is the skip that [nextIndex] asked for, not the user's. */
    private var isSkipping = false

    /** True once in each play of a song, for an error that a new decoder or output can mend. */
    fun mayTryAgain(errorCode: Int): Boolean = errorCode in MENDED_BY_OPENING_AGAIN && takeTry()

    /** True once in each play of a song, whose file was changed since the player opened it. */
    fun mayOpenNewFile(): Boolean = takeTry()

    /** One try for both reasons together, so a broken song never goes round. */
    private fun takeTry(): Boolean = !isTriedAgain.also { isTriedAgain = true }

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
        if (isOwnSkip) isTriedAgain = false else startOver()
    }

    private fun startOver() {
        isTriedAgain = false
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
