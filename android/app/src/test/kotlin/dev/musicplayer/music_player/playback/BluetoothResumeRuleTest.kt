package dev.musicplayer.music_player.playback

import android.view.KeyEvent
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BluetoothResumeRuleTest {
    @Test
    fun playKeyRightAfterBluetoothConnectsIsIgnored() {
        assertTrue(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY, isPlaying = false, msSinceBluetoothConnected = 800))
        assertTrue(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, isPlaying = false, msSinceBluetoothConnected = 0))
    }

    @Test
    fun playKeyLongAfterConnectingIsAllowed() {
        val later = BluetoothResumeRule.AUTO_PLAY_WINDOW_MS + 1
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY, isPlaying = false, msSinceBluetoothConnected = later))
    }

    @Test
    fun playKeyWithNoBluetoothConnectIsAllowed() {
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY, isPlaying = false, msSinceBluetoothConnected = null))
    }

    @Test
    fun pauseAndNextAreNeverIgnored() {
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PAUSE, isPlaying = false, msSinceBluetoothConnected = 100))
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_NEXT, isPlaying = false, msSinceBluetoothConnected = 100))
    }

    @Test
    fun playPauseWhilePlayingIsAllowedSoItCanPause() {
        assertFalse(BluetoothResumeRule.shouldIgnore(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, isPlaying = true, msSinceBluetoothConnected = 100))
    }
}
