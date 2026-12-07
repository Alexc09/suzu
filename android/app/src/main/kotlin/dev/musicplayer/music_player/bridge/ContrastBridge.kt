package dev.musicplayer.music_player.bridge

import android.util.Log
import dev.musicplayer.music_player.system.HighContrastText
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/** Tells Flutter whether Android's "High contrast text" is on, and when that changes. */
class ContrastBridge(
    private val setting: HighContrastText,
    private val events: ContrastEvents,
) : ContrastHostApi {
    private val scope: CoroutineScope = MainScope()

    init {
        setting.listen { isOn ->
            scope.launch {
                try {
                    events.onHighContrastTextChanged(isOn)
                } catch (e: BridgeError) {
                    // No Dart listener (the screen is closing or not set up yet).
                    Log.w(TAG, "Contrast event not delivered: ${e.message}")
                }
            }
        }
    }

    override fun isHighContrastText(): Boolean = setting.isOn()

    fun release() {
        setting.stopListening()
        scope.cancel()
    }

    private companion object {
        const val TAG = "ContrastBridge"
    }
}
