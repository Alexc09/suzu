package dev.musicplayer.music_player.playback

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.bridge.PlaybackSettings
import java.io.File
import java.io.IOException
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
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
        assertEquals(false, PlaybackChoices().isKeepQueueOn)
    }

    @Test
    fun keepsWhatFlutterSentAndTellsListenersOnce() {
        val store = PlaybackChoicesStore(preferences)
        val heard = mutableListOf<PlaybackChoices>()
        store.addListener { heard += it }
        val sent = PlaybackSettings(false, 6_000, 0, false, true, true, true)
        runBlocking {
            store.save(PlaybackSettingsBridge.choicesOf(sent))
            store.save(PlaybackSettingsBridge.choicesOf(sent))
        }
        val expected = PlaybackChoices(false, 6_000, 0, false, true, true, true)
        assertEquals(listOf(expected), heard)
        assertEquals(expected, PlaybackChoicesStore(preferences).choices()) // Read back after a restart.
    }

    @Test
    fun onAFullPhoneThePlayerFollowsAndTheSameChoicesAreWrittenOnceThereIsRoom() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val name = "playback_settings_full"
        val store = PlaybackChoicesStore(context.getSharedPreferences(name, Context.MODE_PRIVATE))
        val heard = mutableListOf<PlaybackChoices>()
        store.addListener { heard += it }
        // Folders in the way of the file and of its safety copy.
        val folder = File(context.dataDir, "shared_prefs")
        val inTheWay = listOf(File(folder, "$name.xml"), File(folder, "$name.xml.bak"))
        inTheWay.forEach { assertTrue(File(it, "in the way").mkdirs()) }
        val chosen = PlaybackChoices(songFadeMs = 6_000)
        assertThrows(IOException::class.java) { runBlocking { store.save(chosen) } }
        assertEquals(listOf(chosen), heard)
        assertEquals(chosen, store.choices())
        assertThrows(IOException::class.java) { runBlocking { store.save(chosen) } }

        inTheWay.forEach { assertTrue(it.deleteRecursively()) }
        runBlocking { store.save(chosen) }
        assertTrue(inTheWay.first().readText().contains("6000"))
        assertEquals(listOf(chosen), heard)
    }
}
