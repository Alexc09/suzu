package dev.musicplayer.music_player.playback

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SecondFreezeRuleTest {
    @Test
    fun `a second freeze in the same play skips the song`() {
        val rule = SecondFreezeRule()
        rule.onSongStarted()
        assertFalse(rule.isSecondFreeze(53))
        assertTrue(rule.isSecondFreeze(53))
    }

    @Test
    fun `a song that froze in an earlier play plays on after its first freeze in a new play`() {
        val rule = SecondFreezeRule()
        rule.onSongStarted()
        assertFalse(rule.isSecondFreeze(54))
        assertTrue(rule.isSecondFreeze(54))
        rule.onSongStarted() // skipped to the next song
        rule.onSongStarted() // later back to song 54
        assertFalse(rule.isSecondFreeze(54))
    }

    @Test
    fun `a freeze in another song is a first freeze`() {
        val rule = SecondFreezeRule()
        assertFalse(rule.isSecondFreeze(53))
        assertFalse(rule.isSecondFreeze(57))
    }
}
