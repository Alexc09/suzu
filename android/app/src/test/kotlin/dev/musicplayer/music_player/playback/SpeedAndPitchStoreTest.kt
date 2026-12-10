package dev.musicplayer.music_player.playback

import android.content.Context
import androidx.media3.common.PlaybackParameters
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import kotlin.math.ln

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
        SpeedAndPitchStore(preferences).save(0.85, -3.0)
        val restored = SpeedAndPitchStore(preferences).parameters() // A new process.
        assertEquals(0.85f, restored.speed, 1e-6f)
        assertEquals(SpeedAndPitch.toPlaybackParameters(1.0, -3.0).pitch, restored.pitch, 1e-6f)
    }

    @Test
    fun aServiceStartedWithoutFlutterKeepsARecordPitchEqualToTheSpeed() {
        // Slowed + reverb like a record: 12 × log2(0.85) semitones.
        SpeedAndPitchStore(preferences).save(0.85, 12 * ln(0.85) / ln(2.0))
        val restored = SpeedAndPitchStore(preferences).parameters()
        assertEquals(restored.speed, restored.pitch, 0f)
    }

    @Test
    fun aWholePitchSavedBeforeRecordPitchesStillPlays() {
        preferences.edit().putFloat("speed", 1.25f).putLong("pitch_semitones", 2).commit()
        val restored = SpeedAndPitchStore(preferences).parameters()
        assertEquals(SpeedAndPitch.toPlaybackParameters(1.0, 2.0).pitch, restored.pitch, 1e-6f)
        SpeedAndPitchStore(preferences).save(1.0, -1.0)
        assertEquals(false, preferences.contains("pitch_semitones"))
        val saved = SpeedAndPitchStore(preferences).parameters()
        assertEquals(SpeedAndPitch.toPlaybackParameters(1.0, -1.0).pitch, saved.pitch, 1e-6f)
    }

    @Test
    fun anUnusableSavedSpeedPlaysNormally() {
        preferences.edit().putFloat("speed", 0f).putFloat("pitch", 2f).commit()
        assertEquals(PlaybackParameters.DEFAULT, SpeedAndPitchStore(preferences).parameters())
    }
}
