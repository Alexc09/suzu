package dev.musicplayer.music_player.sound

import android.media.AudioAttributes
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.util.Log
import androidx.annotation.RequiresApi

/**
 * Watches which output music plays on and calls [onOutputChanged] (on [handler]'s thread) when it
 * changes. Android 13+ says where media is routed; older versions get the priority guess in
 * [OutputRules.routedByPriority].
 */
class OutputDetector(
    private val audioManager: AudioManager,
    private val handler: Handler,
    private val onOutputChanged: (DetectedOutput) -> Unit,
) {
    private var current: DetectedOutput? = null

    private val callback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) = checkSoonAndLater()

        override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) = checkSoonAndLater()
    }
    private val recheck = Runnable { check() }

    /** Registers for device changes and reports the output music plays on now. */
    fun start() {
        audioManager.registerAudioDeviceCallback(callback, handler)
        check()
    }

    fun stop() {
        audioManager.unregisterAudioDeviceCallback(callback)
        handler.removeCallbacks(recheck)
    }

    /** Routing can settle a moment after the device callback, so look again a little later. */
    private fun checkSoonAndLater() {
        check()
        handler.removeCallbacks(recheck)
        handler.postDelayed(recheck, ROUTING_SETTLE_DELAY_MS)
    }

    private fun check() {
        val device = routedMediaDevice()
        val output = device?.let(OutputRules::outputOf) ?: OutputRules.phoneOutput
        if (output == current) return
        current = output
        Log.i(TAG, "Output: ${output.id} (Android device type ${device?.type ?: "none"})")
        onOutputChanged(output)
    }

    private fun routedMediaDevice(): OutputDevice? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            routedForMedia()?.let { return it }
        }
        val outputs = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).map(::deviceOf)
        return OutputRules.routedByPriority(outputs)
    }

    @RequiresApi(Build.VERSION_CODES.TIRAMISU)
    private fun routedForMedia(): OutputDevice? =
        try {
            audioManager.getAudioDevicesForAttributes(mediaAttributes).firstOrNull()?.let(::deviceOf)
        } catch (e: RuntimeException) {
            // Some builds (and test shadows) don't support the call; the priority guess still works.
            Log.w(TAG, "Media routing not available: ${e.message}")
            null
        }

    private fun deviceOf(info: AudioDeviceInfo) = OutputDevice(info.type, info.productName?.toString().orEmpty())

    private companion object {
        const val TAG = "SoundEngine"
        const val ROUTING_SETTLE_DELAY_MS = 750L
        val mediaAttributes: AudioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
    }
}
