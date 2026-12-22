package dev.musicplayer.music_player.playback

import android.view.KeyEvent
import androidx.media3.common.Player

/** Next and Previous of the media card, a headset or a widget, for a queue that has to come back first. */
enum class QueueSkip(private val keyCode: Int) {
    NEXT(KeyEvent.KEYCODE_MEDIA_NEXT) {
        override fun on(player: Player) = player.seekToNext()
    },
    PREVIOUS(KeyEvent.KEYCODE_MEDIA_PREVIOUS) {
        override fun on(player: Player) = player.seekToPrevious()
    };

    /** The same as Media3 does for the key. */
    abstract fun on(player: Player)

    companion object {
        /** Null for other keys, and for the release of a key. */
        fun of(key: KeyEvent): QueueSkip? =
            entries.firstOrNull { it.keyCode == key.keyCode }.takeIf { key.action == KeyEvent.ACTION_DOWN }
    }
}
