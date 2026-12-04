package dev.musicplayer.music_player.playback

import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.view.KeyEvent

/**
 * Bluetooth auto-play is off by default (docs/architecture.md › Kotlin side): many car kits and
 * headsets send a "play" key right after they connect. This guard notices new Bluetooth audio
 * outputs and lets the session drop a start key that arrives just after one connects.
 */
class BluetoothResumeGuard(
    private val audioManager: AudioManager,
    private val nowMs: () -> Long,
    private val handler: Handler,
) {
    private var lastConnectedAtMs: Long? = null
    private var hasSeenInitialDevices = false

    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
            // Android calls this once right after registering, listing devices that were
            // already connected; those did not just connect.
            if (!hasSeenInitialDevices) {
                hasSeenInitialDevices = true
                return
            }
            if (addedDevices.any { it.isSink && it.type in bluetoothOutputTypes() }) {
                lastConnectedAtMs = nowMs()
            }
        }
    }

    fun start() = audioManager.registerAudioDeviceCallback(deviceCallback, handler)

    fun stop() = audioManager.unregisterAudioDeviceCallback(deviceCallback)

    fun shouldIgnore(keyCode: Int, isPlaying: Boolean): Boolean =
        BluetoothResumeRule.shouldIgnore(keyCode, isPlaying, lastConnectedAtMs?.let { nowMs() - it })

    private fun bluetoothOutputTypes(): Set<Int> = buildSet {
        add(AudioDeviceInfo.TYPE_BLUETOOTH_A2DP)
        add(AudioDeviceInfo.TYPE_BLUETOOTH_SCO)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            add(AudioDeviceInfo.TYPE_BLE_HEADSET)
            add(AudioDeviceInfo.TYPE_BLE_SPEAKER)
        }
    }
}

/** The pure decision behind [BluetoothResumeGuard]. */
object BluetoothResumeRule {
    /** How long after a Bluetooth output connects a start key counts as automatic. */
    const val AUTO_PLAY_WINDOW_MS = 5_000L

    private val startKeys = setOf(
        KeyEvent.KEYCODE_MEDIA_PLAY,
        KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
        KeyEvent.KEYCODE_HEADSETHOOK,
    )

    fun shouldIgnore(keyCode: Int, isPlaying: Boolean, msSinceBluetoothConnected: Long?): Boolean =
        !isPlaying &&
            keyCode in startKeys &&
            msSinceBluetoothConnected != null &&
            msSinceBluetoothConnected in 0..AUTO_PLAY_WINDOW_MS
}
