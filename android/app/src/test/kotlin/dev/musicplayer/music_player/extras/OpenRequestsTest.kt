package dev.musicplayer.music_player.extras

import android.content.Intent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class OpenRequestsTest {
    private fun widgetIntent() = Intent().putExtra(OpenRequests.EXTRA_OPEN, OpenRequests.NOW_PLAYING)

    @Test
    fun aWidgetTapIsTakenOnce() {
        val requests = OpenRequests()
        requests.onIntent(widgetIntent())
        assertEquals("now_playing", requests.take())
        assertNull(requests.take())
    }

    @Test
    fun anOrdinaryStartAsksForNothing() {
        val requests = OpenRequests()
        requests.onIntent(Intent())
        requests.onIntent(null)
        assertNull(requests.take())
    }

    @Test
    fun theRequestIsRemovedFromTheIntentSoTurningTheScreenDoesNotOpenItAgain() {
        val requests = OpenRequests()
        val intent = widgetIntent()
        requests.onIntent(intent)
        assertFalse(intent.hasExtra(OpenRequests.EXTRA_OPEN))
    }

    @Test
    fun aRunningAppIsToldWhenARequestArrives() {
        val requests = OpenRequests()
        var told = 0
        requests.onChanged = { told++ }
        requests.onIntent(widgetIntent())
        assertEquals(1, told)
        assertTrue(requests.take() != null)
    }

    @Test
    fun anotherAppCannotAskForAFileThroughMainActivity() {
        val requests = OpenRequests()
        requests.onIntent(Intent().putExtra(OpenRequests.EXTRA_OPEN, OpenRequests.fileOf(-1)))
        assertNull(requests.take())
    }

    @Test
    fun theWidgetsAskUsesTheSameKey() {
        assertEquals("dev.musicplayer.music_player.OPEN", OpenRequests.EXTRA_OPEN)
    }
}
