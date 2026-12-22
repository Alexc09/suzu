package dev.musicplayer.music_player.playback

import android.media.AudioDeviceInfo
import android.media.AudioManager
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.Player
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class PlaybackRulesTest {
    @Test
    fun skipSilenceRunsWhileTheSongStartsQuietly() {
        assertTrue(EdgeSilenceRule.isStillStarting(positionMs = 200, songMsSinceLastSkip = 5_000f))
        // Ten seconds of silence skipped: the position is past the start, but Media3 skipped just now.
        assertTrue(EdgeSilenceRule.isStillStarting(positionMs = 10_000, songMsSinceLastSkip = 100f))
        assertFalse(EdgeSilenceRule.isStillStarting(positionMs = 10_000, songMsSinceLastSkip = 1_000f))
    }

    @Test
    fun skipSilenceIsOffInTheMiddleOfASong() {
        assertTrue(EdgeSilenceRule.shouldSkip(true, isStarting = true, positionMs = 0, durationMs = 200_000))
        assertFalse(EdgeSilenceRule.shouldSkip(true, isStarting = false, positionMs = 100_000, durationMs = 200_000))
        assertTrue(EdgeSilenceRule.shouldSkip(true, isStarting = false, positionMs = 185_000, durationMs = 200_000))
        assertFalse(EdgeSilenceRule.shouldSkip(true, isStarting = false, positionMs = 184_999, durationMs = 200_000))
        assertFalse(EdgeSilenceRule.shouldSkip(false, isStarting = true, positionMs = 0, durationMs = 200_000))
        assertFalse(EdgeSilenceRule.shouldSkip(true, isStarting = false, positionMs = 0, durationMs = null))
    }

    @Test
    fun aCallKeepsTheMusicPausedOnlyWithTheSwitchOff() {
        val focusLoss = Player.PLAYBACK_SUPPRESSION_REASON_TRANSIENT_AUDIO_FOCUS_LOSS
        assertTrue(CallResumeRule.shouldStayPaused(false, focusLoss, AudioManager.MODE_RINGTONE))
        assertTrue(CallResumeRule.shouldStayPaused(false, focusLoss, AudioManager.MODE_IN_CALL))
        assertTrue(CallResumeRule.shouldStayPaused(false, focusLoss, AudioManager.MODE_IN_COMMUNICATION))
        assertFalse(CallResumeRule.shouldStayPaused(true, focusLoss, AudioManager.MODE_IN_CALL))
        // A voice assistant or another app's short sound: Media3 resumes as before.
        assertFalse(CallResumeRule.shouldStayPaused(false, focusLoss, AudioManager.MODE_NORMAL))
        assertFalse(CallResumeRule.shouldStayPaused(false, Player.PLAYBACK_SUPPRESSION_REASON_NONE, AudioManager.MODE_IN_CALL))
    }

    @Test
    fun onlyWiredAndUsbOutputsCountAsHeadphones() {
        assertTrue(HeadphonesAutoPlayRule.isHeadphones(true, AudioDeviceInfo.TYPE_WIRED_HEADPHONES))
        assertTrue(HeadphonesAutoPlayRule.isHeadphones(true, AudioDeviceInfo.TYPE_USB_HEADSET))
        assertFalse(HeadphonesAutoPlayRule.isHeadphones(false, AudioDeviceInfo.TYPE_WIRED_HEADSET)) // The microphone side.
        assertFalse(HeadphonesAutoPlayRule.isHeadphones(true, AudioDeviceInfo.TYPE_BLUETOOTH_A2DP))
        assertFalse(HeadphonesAutoPlayRule.isHeadphones(true, AudioDeviceInfo.TYPE_BUILTIN_SPEAKER))
    }

    @Test
    fun headphonesStartOnlyLoadedMusicThatIsNotPlaying() {
        assertTrue(HeadphonesAutoPlayRule.shouldPlay(true, isPlaying = false, hasSong = true, hasQueueEnded = false))
        assertFalse(HeadphonesAutoPlayRule.shouldPlay(false, isPlaying = false, hasSong = true, hasQueueEnded = false))
        assertFalse(HeadphonesAutoPlayRule.shouldPlay(true, isPlaying = true, hasSong = true, hasQueueEnded = false))
        assertFalse(HeadphonesAutoPlayRule.shouldPlay(true, isPlaying = false, hasSong = false, hasQueueEnded = false))
        assertFalse(HeadphonesAutoPlayRule.shouldPlay(true, isPlaying = false, hasSong = true, hasQueueEnded = true))
    }

    @Test
    fun gaplessOffDropsTheEncoderSilenceInfo() {
        val mp3 = Format.Builder().setSampleMimeType(MimeTypes.AUDIO_RAW).setEncoderDelay(1_105).setEncoderPadding(800).build()
        val kept = GaplessChoiceAudioSink.withoutGaplessInfo(mp3)
        assertEquals(0, kept.encoderDelay)
        assertEquals(0, kept.encoderPadding)
        assertEquals(MimeTypes.AUDIO_RAW, kept.sampleMimeType)
    }
}
