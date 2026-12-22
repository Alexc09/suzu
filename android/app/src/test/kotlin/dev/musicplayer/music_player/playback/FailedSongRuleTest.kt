package dev.musicplayer.music_player.playback

import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class FailedSongRuleTest {
    private val rule = FailedSongRule()

    private fun mayTryAgain() = rule.mayTryAgain(PlaybackException.ERROR_CODE_DECODING_FAILED)

    private fun skipFrom(index: Int) = rule.nextIndex(index, songCount = 3, isRepeatAll = true)

    @Test
    fun `each play of a song has one more try`() {
        for (reason in listOf(
            Player.MEDIA_ITEM_TRANSITION_REASON_AUTO,
            Player.MEDIA_ITEM_TRANSITION_REASON_REPEAT,
            Player.MEDIA_ITEM_TRANSITION_REASON_SEEK,
            Player.MEDIA_ITEM_TRANSITION_REASON_PLAYLIST_CHANGED,
        )) {
            rule.onSongStarted(reason)
            assertTrue(mayTryAgain())
            assertFalse(mayTryAgain())
        }
    }

    @Test
    fun `a song that played to its end or that the user picked ends the row of failures`() {
        for (reason in listOf(Player.MEDIA_ITEM_TRANSITION_REASON_AUTO, Player.MEDIA_ITEM_TRANSITION_REASON_SEEK)) {
            for (index in 0..1) {
                assertEquals(index + 1, skipFrom(index))
                rule.onSongStarted(Player.MEDIA_ITEM_TRANSITION_REASON_SEEK) // The skip itself.
            }
            rule.onSongStarted(reason)
        }
        assertEquals(1, skipFrom(0))
    }

    @Test
    fun `Play after the whole list failed tries everything again`() {
        for (index in 0..1) {
            skipFrom(index)
            rule.onSongStarted(Player.MEDIA_ITEM_TRANSITION_REASON_SEEK)
        }
        mayTryAgain()
        assertNull(skipFrom(2))
        assertTrue(mayTryAgain())
        assertEquals(0, skipFrom(2))
    }
}
