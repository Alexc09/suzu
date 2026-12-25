package dev.musicplayer.music_player.car

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.content.pm.SigningInfo
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.shadow.api.Shadow

@RunWith(RobolectricTestRunner::class)
class CarAppsTest {
    private val packages = ApplicationProvider.getApplicationContext<Context>().packageManager
    private val carApps = CarApps(packages)

    private fun install(appFlags: Int) = shadowOf(packages).installPackage(
        PackageInfo().apply {
            packageName = ANDROID_AUTO
            applicationInfo = ApplicationInfo().apply {
                packageName = ANDROID_AUTO
                flags = appFlags
            }
            signingInfo = Shadow.newInstanceOf(SigningInfo::class.java).also { shadowOf(it).setSignatures(arrayOf(Signature("abcd"))) }
        },
    )

    @Test
    fun `the Android Auto that came with the phone is real, also once updated`() {
        install(ApplicationInfo.FLAG_SYSTEM)
        assertTrue(carApps.isReal(ANDROID_AUTO))
        install(ApplicationInfo.FLAG_SYSTEM or ApplicationInfo.FLAG_UPDATED_SYSTEM_APP)
        assertTrue(carApps.isReal(ANDROID_AUTO))
    }

    @Test
    fun `an installed app with its name and another signature is not`() {
        install(appFlags = 0)
        assertFalse(carApps.isReal(ANDROID_AUTO))
    }

    @Test
    fun `an app that can't be looked up is not`() = assertFalse(carApps.isReal(ANDROID_AUTO))

    @Test
    fun `a media centre is real only in a car`() {
        assertFalse(carApps.isReal("com.android.car.media"))
        shadowOf(packages).setSystemFeature(PackageManager.FEATURE_AUTOMOTIVE, true)
        assertTrue(carApps.isReal("com.android.car.media"))
    }

    private companion object {
        const val ANDROID_AUTO = "com.google.android.projection.gearhead"
    }
}
