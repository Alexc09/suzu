package dev.musicplayer.music_player.playback

import org.junit.Assert.assertEquals
import org.junit.Test

class SleepControlsLinkTest {
    private class FakeTimer(override val status: SleepTimerStatus) : SleepControls {
        val calls = mutableListOf<String>()

        override fun startMinutes(minutes: Int) {
            calls += "$minutes minutes"
        }

        override fun startEndOfSong() {
            calls += "end of song"
        }

        override fun turnOff() {
            calls += "off"
        }
    }

    @Test
    fun callsReachTheServicesTimer() {
        val link = SleepControlsLink()
        val timer = FakeTimer(SleepTimerStatus.EndOfSong)
        link.link(timer)
        link.startMinutes(30)
        link.startEndOfSong()
        link.turnOff()
        assertEquals(listOf("30 minutes", "end of song", "off"), timer.calls)
        assertEquals(SleepTimerStatus.EndOfSong, link.status)
    }

    @Test
    fun anOldServiceCannotUnlinkTheNewOne() {
        val link = SleepControlsLink()
        val old = FakeTimer(SleepTimerStatus.Off)
        val current = FakeTimer(SleepTimerStatus.EndOfSong)
        link.link(old)
        link.link(current)
        link.unlink(old)
        assertEquals(SleepTimerStatus.EndOfSong, link.status)
    }

    @Test
    fun withoutAServiceTheTimerIsOffAndTheAppIsTold() {
        val link = SleepControlsLink()
        link.startMinutes(30)
        assertEquals(SleepTimerStatus.Off, link.status)
        val timer = FakeTimer(SleepTimerStatus.EndOfSong)
        val told = mutableListOf<SleepTimerStatus>()
        link.link(timer)
        link.addListener(told::add)
        link.unlink(timer)
        assertEquals(listOf<SleepTimerStatus>(SleepTimerStatus.Off), told)
    }
}
