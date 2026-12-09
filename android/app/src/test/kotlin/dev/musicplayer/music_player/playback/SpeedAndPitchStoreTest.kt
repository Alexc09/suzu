package dev.musicplayer.music_player.playback

import android.content.Context
import androidx.media3.common.PlaybackParameters
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class SpeedAndPitchStoreTest {
    private val preferences = ApplicationProvider.getApplicationContext<Context>()
        .getSharedPreferences("speed_and_pitch_test", Context.MODE_PRIVATE)

    @Test
    fun normalUntilFlutterSendsAValue() {
        assertEquals(PlaybackParameters.DEFAULT, SpeedAndPitchStore(preferences).parameters())
    }

    @Test
    fun aServiceStartedWithoutFlutterGetsTheLastSpeedAndPitch() {
        SpeedAndPitchStore(preferences).save(0.85, -3)
        val restored = SpeedAndPitchStore(preferences).parameters() // A new process.
        assertEquals(0.85f, restored.speed, 1e-6f)
        assertEquals(SpeedAndPitch.toPlaybackParameters(1.0, -3).pitch, restored.pitch, 1e-6f)
    }

    @Test
    fun anUnusableSavedSpeedPlaysNormally() {
        preferences.edit().putFloat("speed", 0f).putLong("pitch_semitones", 2).commit()
        assertEquals(PlaybackParameters.DEFAULT, SpeedAndPitchStore(preferences).parameters())
    }
}
