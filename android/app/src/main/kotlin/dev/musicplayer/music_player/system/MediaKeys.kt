package dev.musicplayer.music_player.system

import android.media.AudioManager
import android.view.KeyEvent

/**
 * The buttons of wired headphones and media keys of a keyboard, which Android sends as key presses to
 * the app in front. Android hands them on to the media session only when no view of the window takes
 * them. Flutter's view takes every key from the first typing on, because it keeps the focus then, and
 * Flutter gives back what it has no use for only inside the window. So the window's activity asks here
 * before its views.
 */
class MediaKeys(private val audioManager: AudioManager) {
    /**
     * True when [event] was a media key: it is on its way to the media session Android picks, as if no
     * view had taken it. Presses and releases go on one by one, so the session counts the clicks.
     */
    fun handOn(event: KeyEvent): Boolean {
        if (event.keyCode !in KEY_CODES) return false
        audioManager.dispatchMediaKeyEvent(event)
        return true
    }

    private companion object {
        val KEY_CODES = setOf(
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
    }
}
