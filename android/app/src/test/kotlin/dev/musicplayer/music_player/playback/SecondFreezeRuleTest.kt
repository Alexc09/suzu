package dev.musicplayer.music_player.playback

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SecondFreezeRuleTest {
    private var nowMs = 0L
    private val rule = SecondFreezeRule { nowMs }

    @Test
    fun `a second freeze in the same play skips the song`() {
        rule.onSongStarted()
        assertFalse(rule.isSecondFreeze(53))
        assertTrue(rule.isSecondFreeze(53))
    }

    @Test
    fun `a song that froze in an earlier play plays on after its first freeze in a new play`() {
        rule.onSongStarted()
        assertFalse(rule.isSecondFreeze(54))
        assertTrue(rule.isSecondFreeze(54))
        rule.onSongStarted() // skipped to the next song
        rule.onSongStarted() // later back to song 54
        assertFalse(rule.isSecondFreeze(54))
    }

    @Test
    fun `a freeze in another song is a first freeze`() {
        assertFalse(rule.isSecondFreeze(53))
        assertFalse(rule.isSecondFreeze(57))
    }

    @Test
    fun `a freeze after a minute of good playing is a first freeze`() {
        rule.onIsPlayingChanged(true)
        assertFalse(rule.isSecondFreeze(53))
        nowMs += 60_000
        assertFalse(rule.isSecondFreeze(53))
        nowMs += 6_000
        assertTrue(rule.isSecondFreeze(53))
    }
}
