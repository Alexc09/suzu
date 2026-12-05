package dev.musicplayer.music_player.battery

import android.content.Context
import android.os.PowerManager
import androidx.test.core.app.ApplicationProvider
import dev.musicplayer.music_player.bridge.BatteryUse
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf

/**
 * The reader against Robolectric's PowerManager. This project's Robolectric runs Android 7.0
 * (the only android-all jar it uses), which has no "Restricted" check, so that path is covered
 * by BatteryUseRuleTest only.
 */
@RunWith(RobolectricTestRunner::class)
class BatteryUseReaderTest {
    private val context: Context = ApplicationProvider.getApplicationContext()
    private val powerManager = shadowOf(context.getSystemService(PowerManager::class.java))

    @Test
    fun aFreshInstallIsOptimised() {
        assertEquals(BatteryUse.OPTIMISED, BatteryUseReader(context).read())
    }

    @Test
    fun anExemptAppIsUnrestricted() {
        powerManager.setIgnoringBatteryOptimizations(context.packageName, true)
        assertEquals(BatteryUse.UNRESTRICTED, BatteryUseReader(context).read())
    }

    @Test
    fun theStateIsReadAgainOnEveryCall() {
        val reader = BatteryUseReader(context)
        assertEquals(BatteryUse.OPTIMISED, reader.read())
        powerManager.setIgnoringBatteryOptimizations(context.packageName, true)
        assertEquals(BatteryUse.UNRESTRICTED, reader.read())
    }
}
