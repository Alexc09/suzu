package dev.musicplayer.music_player.bridge

import android.content.Context
import android.view.accessibility.AccessibilityManager
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** How long a message with Undo stays, with Android's "Time to take action" on and off. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class TimeToActBridgeTest {
    private val context: Context = RuntimeEnvironment.getApplication()
    private val bridge = TimeToActBridge(context)
    private val setting = shadowOf(context.getSystemService(AccessibilityManager::class.java))

    @Test
    fun `the setting on Default keeps the normal time`() {
        assertEquals(NORMAL_MS, bridge.recommendedMs(NORMAL_MS))
    }

    @Test
    fun `a longer time for controls is used`() {
        setting.setInteractiveUiTimeout(30_000)
        assertEquals(30_000L, bridge.recommendedMs(NORMAL_MS))
    }

    @Test
    fun `a longer time for reading is used`() {
        setting.setNonInteractiveUiTimeout(10_000)
        assertEquals(10_000L, bridge.recommendedMs(NORMAL_MS))
    }

    @Test
    @Config(sdk = [28])
    fun `before Android 10 it is the normal time`() {
        assertEquals(NORMAL_MS, bridge.recommendedMs(NORMAL_MS))
    }

    private companion object {
        const val NORMAL_MS = 5_000L
    }
}
