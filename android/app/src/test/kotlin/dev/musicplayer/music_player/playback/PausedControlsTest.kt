package dev.musicplayer.music_player.playback

import android.content.Context
import androidx.media3.common.ForwardingPlayer
import androidx.media3.common.Player
import androidx.media3.common.Timeline
import androidx.media3.exoplayer.ExoPlayer
import androidx.test.core.app.ApplicationProvider
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class PausedControlsTest {
    private class StatePlayer(player: Player) : ForwardingPlayer(player) {
        var playing = false
        var state = Player.STATE_READY

        override fun isPlaying() = playing

        override fun getPlaybackState() = state
    }

    private val alarm = object : ShowAgainAlarm {
        var delayMs: Long? = null

        override fun setIn(delayMs: Long) {
            this.delayMs = delayMs
        }

        override fun cancel() {
            delayMs = null
        }
    }
    private val stay = object : ServiceStay {
        var isOn = false

        override fun begin() {
            isOn = true
        }

        override fun end() {
            isOn = false
        }
    }
    private val exoPlayer = ExoPlayer.Builder(ApplicationProvider.getApplicationContext<Context>()).build()
    private val player = StatePlayer(exoPlayer)
    private var nowMs = 0L
    private var shown = 0
    private val controls = PausedControls(player, alarm, stay, { nowMs }) { shown++ }

    @After
    fun tearDown() = exoPlayer.release()

    private fun setPlaying(isPlaying: Boolean) {
        player.playing = isPlaying
        controls.onIsPlayingChanged(isPlaying)
    }

    private fun ringAlarm() {
        nowMs += requireNotNull(alarm.delayMs)
        alarm.delayMs = null
        controls.onAlarm()
    }

    @Test
    fun pausedMusicIsShownAgainAndAgainUntilItPlays() {
        setPlaying(true)
        assertTrue(stay.isOn)
        assertNull(alarm.delayMs)
        setPlaying(false)
        ringAlarm()
        ringAlarm()
        assertEquals(2, shown)
        assertTrue(stay.isOn)
        setPlaying(true)
        assertNull(alarm.delayMs)
    }

    @Test
    fun theLatestAlarmStillComesBeforeAndroidHidesTheCard() {
        setPlaying(true)
        setPlaying(false)
        val latestMs = requireNotNull(alarm.delayMs) * (1 + ALARM_DELAY_AT_MOST)
        assertTrue(latestMs < CARD_HIDDEN_AFTER_MS)
    }

    @Test
    fun itStopsShowingAfterTwelveHours() {
        setPlaying(true)
        setPlaying(false)
        while (alarm.delayMs != null) ringAlarm()
        assertTrue(nowMs in PausedControls.SHOW_FOR_AT_MOST_MS..PausedControls.SHOW_FOR_AT_MOST_MS + PausedControls.SHOW_AGAIN_EVERY_MS)
    }

    @Test
    fun aSwipedAwayCardStaysAway() {
        setPlaying(true)
        // Android's card sends a stop: the player goes idle, then says it no longer plays.
        controls.onStoppedByController()
        player.state = Player.STATE_IDLE
        setPlaying(false)
        assertNull(alarm.delayMs)
        assertFalse(stay.isOn)
        controls.onAlarm()
        assertEquals(0, shown)
    }

    @Test
    fun closingTheAppEndsPausedMusicButNotPlayingMusic() {
        setPlaying(true)
        controls.onAppClosed()
        assertTrue(stay.isOn)
        setPlaying(false)
        controls.onAppClosed()
        assertFalse(stay.isOn)
        assertNull(alarm.delayMs)
    }

    @Test
    fun anEmptiedQueueEndsIt() {
        setPlaying(true)
        setPlaying(false)
        controls.onTimelineChanged(Timeline.EMPTY, Player.TIMELINE_CHANGE_REASON_PLAYLIST_CHANGED)
        assertFalse(stay.isOn)
        assertNull(alarm.delayMs)
    }

    private companion object {
        /** AlarmManager.set: its window is three quarters of the time until the alarm. */
        const val ALARM_DELAY_AT_MOST = 0.75

        /** Android's media card goes this long after the pause, or after it was posted anew. */
        const val CARD_HIDDEN_AFTER_MS = 10 * 60_000L
    }
}
