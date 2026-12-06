package dev.musicplayer.music_player.playback

import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Handler

/**
 * Settings › Playback › "Play when headphones are plugged in" (off by default): wired and USB
 * headphones start the loaded music. Bluetooth has its own switch (Car and Bluetooth). Like the
 * Bluetooth guard it works while the playback service runs: Android sends no "plugged in" news to
 * an app that is not running.
 */
object HeadphonesAutoPlayRule {
    /** Same wait as Bluetooth auto-play: Android needs a moment to move the sound to the new output. */
    const val AUTO_PLAY_DELAY_MS = BluetoothResumeRule.AUTO_PLAY_DELAY_MS

    val headphoneTypes = setOf(
        AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
        AudioDeviceInfo.TYPE_USB_HEADSET,
        AudioDeviceInfo.TYPE_USB_DEVICE,
    )

    fun isHeadphones(isSink: Boolean, type: Int): Boolean = isSink && type in headphoneTypes

    /** The switch is on, nothing plays, and a song is loaded that has not finished the queue. */
    fun shouldPlay(isOn: Boolean, isPlaying: Boolean, hasSong: Boolean, hasQueueEnded: Boolean): Boolean =
        isOn && !isPlaying && hasSong && !hasQueueEnded
}

class HeadphonesAutoPlay(
    private val audioManager: AudioManager,
    private val handler: Handler,
    private val isOn: () -> Boolean,
    private val onPlugged: () -> Unit,
) {
    private var hasSeenInitialDevices = false
    private val play = Runnable { onPlugged() }

    private val deviceCallback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
            // The first call lists the devices already there when registering: none was just plugged in.
            if (!hasSeenInitialDevices) {
                hasSeenInitialDevices = true
                return
            }
            if (!isOn() || addedDevices.none { HeadphonesAutoPlayRule.isHeadphones(it.isSink, it.type) }) return
            handler.removeCallbacks(play)
            handler.postDelayed(play, HeadphonesAutoPlayRule.AUTO_PLAY_DELAY_MS)
        }
    }

    fun start() = audioManager.registerAudioDeviceCallback(deviceCallback, handler)

    fun stop() {
        handler.removeCallbacks(play)
        audioManager.unregisterAudioDeviceCallback(deviceCallback)
    }
}
