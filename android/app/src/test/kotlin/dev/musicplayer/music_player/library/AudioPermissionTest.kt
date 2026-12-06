package dev.musicplayer.music_player.library

import android.Manifest
import android.app.Activity
import android.os.Build
import kotlinx.coroutines.CoroutineStart
import kotlinx.coroutines.async
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** Onboarding asks for music alone; notifications come later, on their own (review R2-E05). */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [Build.VERSION_CODES.UPSIDE_DOWN_CAKE])
class AudioPermissionTest {
    private val activity: Activity = Robolectric.buildActivity(Activity::class.java).setup().get()
    private val permission = AudioPermission(activity)

    /** Starts [ask], answers Android's dialog with [grant], and returns what was asked and the result. */
    private fun answer(ask: suspend () -> Boolean, grant: Boolean): Pair<Array<String>, Boolean> =
        runBlocking {
            val result = async(start = CoroutineStart.UNDISPATCHED) { ask() }
            val asked = shadowOf(activity).lastRequestedPermission
            if (grant) shadowOf(activity).grantPermissions(*asked.requestedPermissions)
            permission.onRequestPermissionsResult(asked.requestCode)
            asked.requestedPermissions to result.await()
        }

    @Test
    fun musicAccessAsksOnlyForMusic() {
        val (asked, granted) = answer({ permission.request() }, grant = true)

        assertArrayEquals(arrayOf(Manifest.permission.READ_MEDIA_AUDIO), asked)
        assertTrue(granted)
    }

    @Test
    fun notificationsAreAskedOnTheirOwn() {
        val (asked, granted) = answer({ permission.requestNotifications() }, grant = false)

        assertArrayEquals(arrayOf(Manifest.permission.POST_NOTIFICATIONS), asked)
        assertEquals(false, granted)
    }
}
