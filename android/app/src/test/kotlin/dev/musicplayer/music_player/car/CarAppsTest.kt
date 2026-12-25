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

    private fun isReal(packageName: String) = carApps.isReal(packageName, uid = CALLER, isNameVerified = true)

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
        assertTrue(isReal(ANDROID_AUTO))
        install(ApplicationInfo.FLAG_SYSTEM or ApplicationInfo.FLAG_UPDATED_SYSTEM_APP)
        assertTrue(isReal(ANDROID_AUTO))
    }

    @Test
    fun `an installed app with its name and another signature is not`() {
        install(appFlags = 0)
        assertFalse(isReal(ANDROID_AUTO))
    }

    @Test
    fun `a name that Media3 could not check counts only when it is the caller's own`() {
        install(ApplicationInfo.FLAG_SYSTEM)
        assertFalse(carApps.isReal(ANDROID_AUTO, CALLER, isNameVerified = false))
        shadowOf(packages).setPackagesForUid(CALLER, "com.example.other")
        assertFalse(carApps.isReal(ANDROID_AUTO, CALLER, isNameVerified = false))
        shadowOf(packages).setPackagesForUid(CALLER, ANDROID_AUTO)
        assertTrue(carApps.isReal(ANDROID_AUTO, CALLER, isNameVerified = false))
    }

    @Test
    fun `an app that can't be looked up is not`() = assertFalse(isReal(ANDROID_AUTO))

    @Test
    fun `a media centre is real only in a car`() {
        assertFalse(isReal("com.android.car.media"))
        shadowOf(packages).setSystemFeature(PackageManager.FEATURE_AUTOMOTIVE, true)
        assertTrue(isReal("com.android.car.media"))
    }

    private companion object {
        const val CALLER = 10_123
        const val ANDROID_AUTO = "com.google.android.projection.gearhead"
    }
}
