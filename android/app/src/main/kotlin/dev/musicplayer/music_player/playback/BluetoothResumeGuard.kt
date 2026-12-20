package dev.musicplayer.music_player.playback

import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.view.KeyEvent

/**
 * Bluetooth auto-play (Settings › Car and Bluetooth › "Start playing when Bluetooth connects",
 * off by default). Many car kits and headsets send a "play" key right after they connect, so this
 * guard notices new Bluetooth audio outputs and:
 * - with the switch off, lets the session drop a start key that arrives just after one connects;
 * - with the switch on, calls [onAutoPlay] once the sound has moved to the new output, and drops
 *   a play/pause key that would stop that music again.
 * It works while the playback service runs (the app is open, or music is loaded in the
 * background); no receiver in the manifest starts a closed app.
 */
class BluetoothResumeGuard(
    private val audioManager: AudioManager,
    private val nowMs: () -> Long,
    private val handler: Handler,
    private val isAutoPlayOn: () -> Boolean,
    private val onAutoPlay: () -> Unit,
) {
    private var lastConnectedAtMs: Long? = null
    private var startedWithBluetoothAtMs: Long? = null
    private var hasSeenInitialDevices = false
    private val autoPlay = Runnable { onAutoPlay() }

    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
            // Android calls this once right after registering, listing devices that were
            // already connected; those did not just connect.
            if (!hasSeenInitialDevices) {
                hasSeenInitialDevices = true
                if (hasBluetoothOutput(addedDevices)) startedWithBluetoothAtMs = nowMs()
                return
            }
            if (!hasBluetoothOutput(addedDevices)) return
            lastConnectedAtMs = nowMs()
            if (addedDevices.any { it.isSink && it.type in musicOutputTypes() } && isAutoPlayOn()) {
                handler.removeCallbacks(autoPlay)
                handler.postDelayed(autoPlay, BluetoothResumeRule.AUTO_PLAY_DELAY_MS)
            }
        }
    }

    fun start() = audioManager.registerAudioDeviceCallback(deviceCallback, handler)

    fun stop() {
        handler.removeCallbacks(autoPlay)
        audioManager.unregisterAudioDeviceCallback(deviceCallback)
    }

    fun shouldIgnore(keyCode: Int, isPlaying: Boolean): Boolean =
        BluetoothResumeRule.shouldIgnore(keyCode, isPlaying, lastConnectedAtMs?.let { nowMs() - it }, isAutoPlayOn())

    /**
     * For a key that would bring a saved queue back. Android's Bluetooth starts this service when a
     * device connects, to look for music to browse, so a device that is there at the start may just
     * have connected.
     */
    fun shouldIgnoreAfterStart(keyCode: Int): Boolean = BluetoothResumeRule.shouldIgnore(
        keyCode,
        isPlaying = false,
        msSinceBluetoothConnected = startedWithBluetoothAtMs?.let { nowMs() - it },
        isAutoPlayOn(),
    )

    private fun hasBluetoothOutput(devices: Array<out AudioDeviceInfo>) =
        devices.any { it.isSink && it.type in bluetoothOutputTypes() }

    /** Bluetooth outputs that may send an automatic key, calls (SCO) included. */
    private fun bluetoothOutputTypes(): Set<Int> = musicOutputTypes() + AudioDeviceInfo.TYPE_BLUETOOTH_SCO

    /** Bluetooth outputs for music: auto-play starts only for these, never for a call headset. */
    private fun musicOutputTypes(): Set<Int> = buildSet {
        add(AudioDeviceInfo.TYPE_BLUETOOTH_A2DP)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            add(AudioDeviceInfo.TYPE_BLE_HEADSET)
            add(AudioDeviceInfo.TYPE_BLE_SPEAKER)
        }
    }
}

/** The pure decisions behind [BluetoothResumeGuard]. */
object BluetoothResumeRule {
    /** How long after a Bluetooth output connects a start key counts as automatic. */
    const val AUTO_PLAY_WINDOW_MS = 5_000L

    /**
     * How long auto-play waits after the output appears: Android can take a moment to move the
     * sound there (the sound engine re-checks the output after 750 ms for the same reason), and
     * music must not start on the phone speaker.
     */
    const val AUTO_PLAY_DELAY_MS = 1_000L

    private val startKeys = setOf(
        KeyEvent.KEYCODE_MEDIA_PLAY,
        KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE,
        KeyEvent.KEYCODE_HEADSETHOOK,
    )
    private val toggleKeys = setOf(KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, KeyEvent.KEYCODE_HEADSETHOOK)

    fun shouldIgnore(keyCode: Int, isPlaying: Boolean, msSinceBluetoothConnected: Long?, isAutoPlayOn: Boolean): Boolean {
        val isJustAfterConnect = msSinceBluetoothConnected != null && msSinceBluetoothConnected in 0..AUTO_PLAY_WINDOW_MS
        if (!isJustAfterConnect) return false
        // Auto-play on: the music should play, so only a toggle that would stop it is dropped.
        return if (isAutoPlayOn) isPlaying && keyCode in toggleKeys else !isPlaying && keyCode in startKeys
    }

    /**
     * Whether auto-play resumes now: the switch is on, nothing plays yet, and a song is loaded
     * that has not finished the queue (a finished queue stays finished).
     */
    fun shouldResume(isAutoPlayOn: Boolean, isPlaying: Boolean, hasSong: Boolean, hasQueueEnded: Boolean): Boolean =
        isAutoPlayOn && !isPlaying && hasSong && !hasQueueEnded
}
