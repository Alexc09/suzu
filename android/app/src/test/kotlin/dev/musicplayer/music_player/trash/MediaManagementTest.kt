package dev.musicplayer.music_player.trash

import android.app.Activity
import android.app.AppOpsManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** Settings › Library › Delete without asking: Android 12's "Media management" access. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [Build.VERSION_CODES.UPSIDE_DOWN_CAKE])
class MediaManagementTest {
    private val activity: Activity = Robolectric.buildActivity(Activity::class.java).setup().get()

    private fun setMediaManagementMode(mode: Int) {
        val appOps = activity.getSystemService(AppOpsManager::class.java)
        shadowOf(appOps).setMode(
            AppOpsManager.permissionToOp(android.Manifest.permission.MANAGE_MEDIA),
            activity.applicationInfo.uid,
            activity.packageName,
            mode,
        )
    }

    @Test
    fun isOffUntilTheUserTurnsItOn() {
        setMediaManagementMode(AppOpsManager.MODE_ERRORED)

        assertEquals(MediaManagement.Access.OFF, MediaManagement(activity).access())
    }

    @Test
    fun isOnOnceTheUserTurnedItOn() {
        setMediaManagementMode(AppOpsManager.MODE_ALLOWED)

        assertEquals(MediaManagement.Access.ON, MediaManagement(activity).access())
    }

    @Test
    fun isNotAvailableBeforeAndroid12() {
        val access = MediaManagement(activity, sdkInt = Build.VERSION_CODES.R).access()

        assertEquals(MediaManagement.Access.NOT_AVAILABLE, access)
    }

    @Test
    fun opensTheMediaManagementPageForThisApp() {
        MediaManagement(activity).openSettings()

        val opened = shadowOf(activity).nextStartedActivity
        assertEquals(Settings.ACTION_REQUEST_MANAGE_MEDIA, opened.action)
        assertEquals(Uri.parse("package:${activity.packageName}"), opened.data)
    }

    @Test
    fun refusesToOpenThePageBeforeAndroid12() {
        assertThrows(IllegalStateException::class.java) {
            MediaManagement(activity, sdkInt = Build.VERSION_CODES.R).openSettings()
        }
    }
}
