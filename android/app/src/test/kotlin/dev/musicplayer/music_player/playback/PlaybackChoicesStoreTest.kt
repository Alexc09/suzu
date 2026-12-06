package dev.musicplayer.music_player.playback

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.bridge.PlaybackSettings
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class PlaybackChoicesStoreTest {
    private val preferences = ApplicationProvider.getApplicationContext<Context>()
        .getSharedPreferences("playback_settings_test", Context.MODE_PRIVATE)

    @Test
    fun startsWithTheDesignDefaults() {
        assertEquals(PlaybackChoices(), PlaybackChoicesStore(preferences).choices())
        assertEquals(true, PlaybackChoices().isGapless)
        assertEquals(0L, PlaybackChoices().songFadeMs)
        assertEquals(true, PlaybackChoices().isResumeAfterCallOn)
        assertEquals(0L, PlaybackChoices().pauseFadeMs)
    }

    @Test
    fun keepsWhatFlutterSentAndTellsListenersOnce() {
        val store = PlaybackChoicesStore(preferences)
        val heard = mutableListOf<PlaybackChoices>()
        store.addListener { heard += it }
        val sent = PlaybackSettings(false, 6_000, 0, false, true, true)
        store.save(PlaybackSettingsBridge.choicesOf(sent))
        store.save(PlaybackSettingsBridge.choicesOf(sent))
        val expected = PlaybackChoices(false, 6_000, 0, false, true, true)
        assertEquals(listOf(expected), heard)
        assertEquals(expected, PlaybackChoicesStore(preferences).choices()) // Read back after a restart.
    }
}
