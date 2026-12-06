package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SleepControlsLinkTest {
    private class Recorder : SleepControls {
        val calls = mutableListOf<String>()

        override fun fadeOutAndPause(fadeMs: Long) {
            calls += "fade $fadeMs"
        }

        override fun setPauseAtEndOfSong(isOn: Boolean) {
            calls += "end $isOn"
        }
    }

    @Test
    fun callsReachTheLinkedPlayerExtras() {
        val link = SleepControlsLink()
        val extras = Recorder()
        assertFalse(link.isLinked)
        link.link(extras)
        assertTrue(link.isLinked)
        link.fadeOutAndPause(5_000)
        link.setPauseAtEndOfSong(true)
        assertEquals(listOf("fade 5000", "end true"), extras.calls)
    }

    @Test
    fun anOldServiceCannotUnlinkTheNewOne() {
        val link = SleepControlsLink()
        val old = Recorder()
        val current = Recorder()
        link.link(old)
        link.link(current)
        link.unlink(old)
        assertTrue(link.isLinked)
        link.unlink(current)
        assertFalse(link.isLinked)
    }

    @Test
    fun withNothingLinkedCallsAreIgnored() {
        SleepControlsLink().fadeOutAndPause(1_000)
    }
}
