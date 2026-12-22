package dev.musicplayer.music_player.system

import android.content.Context
import android.media.AudioManager
import android.view.KeyEvent
import android.view.View
import dev.musicplayer.music_player.MainActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf

/** Keys pressed in the app's window while a text field has the focus: Flutter's view then takes every key. */
@RunWith(RobolectricTestRunner::class)
class MediaKeysTest {
    /** Stands in for Flutter's view with a focused text field. */
    private class ViewThatTakesEveryKey(context: Context) : View(context) {
        val taken = mutableListOf<KeyEvent>()

        override fun dispatchKeyEvent(event: KeyEvent): Boolean {
            taken += event
            return true
        }
    }

    // Attached but not created: creating it would start the Flutter engine.
    private val activity = Robolectric.buildActivity(MainActivity::class.java).get()
    private val view = ViewThatTakesEveryKey(activity)

    @Before
    fun focusTheView() {
        view.isFocusable = true
        view.isFocusableInTouchMode = true
        activity.window.setContentView(view)
        // A view with no size gets no focus.
        val exactly = View.MeasureSpec.makeMeasureSpec(500, View.MeasureSpec.EXACTLY)
        activity.window.decorView.measure(exactly, exactly)
        activity.window.decorView.layout(0, 0, 500, 500)
        assertTrue(view.requestFocus())
    }

    @Test
    fun eachMediaKeyGoesToThePlayerOnceDownAndUp() {
        val keys = listOf(
            KeyEvent.KEYCODE_HEADSETHOOK,
            KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
            KeyEvent.KEYCODE_MEDIA_PLAY,
            KeyEvent.KEYCODE_MEDIA_PAUSE,
            KeyEvent.KEYCODE_MEDIA_NEXT,
            KeyEvent.KEYCODE_MEDIA_PREVIOUS,
            KeyEvent.KEYCODE_MEDIA_STOP,
            KeyEvent.KEYCODE_MEDIA_FAST_FORWARD,
            KeyEvent.KEYCODE_MEDIA_REWIND,
        )
        keys.forEach(::press)
        assertEquals(keys.flatMap(::downAndUp), sentToPlayer())
        assertEquals(emptyList<Pair<Int, Int>>(), view.taken.map(::codeAndAction))
    }

    @Test
    fun everyPressOfATripleClickGoesOn() {
        repeat(3) { press(KeyEvent.KEYCODE_HEADSETHOOK) }
        assertEquals(List(3) { downAndUp(KeyEvent.KEYCODE_HEADSETHOOK) }.flatten(), sentToPlayer())
    }

    @Test
    fun volumeKeysAndTypingStayWithTheView() {
        val keys = listOf(
            KeyEvent.KEYCODE_VOLUME_UP,
            KeyEvent.KEYCODE_VOLUME_DOWN,
            KeyEvent.KEYCODE_VOLUME_MUTE,
            KeyEvent.KEYCODE_A,
            KeyEvent.KEYCODE_SPACE,
            KeyEvent.KEYCODE_ENTER,
        )
        keys.forEach(::press)
        assertEquals(keys.flatMap(::downAndUp), view.taken.map(::codeAndAction))
        assertEquals(emptyList<Pair<Int, Int>>(), sentToPlayer())
    }

    private fun press(keyCode: Int) {
        activity.window.decorView.dispatchKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
        activity.window.decorView.dispatchKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
    }

    private fun sentToPlayer() =
        shadowOf(activity.getSystemService(AudioManager::class.java)).dispatchedMediaKeyEvents.map(::codeAndAction)

    private fun downAndUp(keyCode: Int) = listOf(keyCode to KeyEvent.ACTION_DOWN, keyCode to KeyEvent.ACTION_UP)

    private fun codeAndAction(event: KeyEvent) = event.keyCode to event.action
}
