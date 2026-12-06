package dev.musicplayer.music_player.playback

import android.view.KeyEvent
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BluetoothResumeRuleTest {
    @Test
    fun playKeyRightAfterBluetoothConnectsIsIgnored() {
        assertTrue(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY, isPlaying = false, msSinceBluetoothConnected = 800, isAutoPlayOn = false))
        assertTrue(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, isPlaying = false, msSinceBluetoothConnected = 0, isAutoPlayOn = false))
    }

    @Test
    fun playKeyLongAfterConnectingIsAllowed() {
        val later = BluetoothResumeRule.AUTO_PLAY_WINDOW_MS + 1
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY, isPlaying = false, msSinceBluetoothConnected = later, isAutoPlayOn = false))
    }

    @Test
    fun playKeyWithNoBluetoothConnectIsAllowed() {
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY, isPlaying = false, msSinceBluetoothConnected = null, isAutoPlayOn = false))
    }

    @Test
    fun pauseAndNextAreNeverIgnored() {
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PAUSE, isPlaying = false, msSinceBluetoothConnected = 100, isAutoPlayOn = false))
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_NEXT, isPlaying = false, msSinceBluetoothConnected = 100, isAutoPlayOn = false))
    }

    @Test
    fun playPauseWhilePlayingIsAllowedSoItCanPause() {
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, isPlaying = true, msSinceBluetoothConnected = 100, isAutoPlayOn = false))
    }

    @Test
    fun withAutoPlayOnTheCarsPlayKeyIsLetThrough() {
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, isPlaying = false, msSinceBluetoothConnected = 800, isAutoPlayOn = true))
    }

    @Test
    fun withAutoPlayOnAToggleRightAfterConnectingCannotStopTheMusic() {
        assertTrue(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, isPlaying = true, msSinceBluetoothConnected = 1_500, isAutoPlayOn = true))
        assertTrue(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_HEADSETHOOK, isPlaying = true, msSinceBluetoothConnected = 1_500, isAutoPlayOn = true))
        // An explicit Pause key still pauses.
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PAUSE, isPlaying = true, msSinceBluetoothConnected = 1_500, isAutoPlayOn = true))
        val later = BluetoothResumeRule.AUTO_PLAY_WINDOW_MS + 1
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, isPlaying = true, msSinceBluetoothConnected = later, isAutoPlayOn = true))
    }

    @Test
    fun autoPlayResumesOnlyWhenOnWithASongLoadedAndNothingPlaying() {
        assertTrue(BluetoothResumeRule.shouldResume(isAutoPlayOn = true, isPlaying = false, hasSong = true, hasQueueEnded = false))
        assertFalse(BluetoothResumeRule.shouldResume(isAutoPlayOn = false, isPlaying = false, hasSong = true, hasQueueEnded = false))
        assertFalse(BluetoothResumeRule.shouldResume(isAutoPlayOn = true, isPlaying = true, hasSong = true, hasQueueEnded = false))
        assertFalse(BluetoothResumeRule.shouldResume(isAutoPlayOn = true, isPlaying = false, hasSong = false, hasQueueEnded = false))
        assertFalse(BluetoothResumeRule.shouldResume(isAutoPlayOn = true, isPlaying = false, hasSong = true, hasQueueEnded = true))
    }
}
