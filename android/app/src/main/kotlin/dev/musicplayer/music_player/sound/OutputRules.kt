package dev.musicplayer.music_player.sound

import android.media.AudioDeviceInfo
import dev.musicplayer.music_player.bridge.SoundOutputKind

/** An audio output device as Android reports it: its type number and its product name. */
data class OutputDevice(val type: Int, val productName: String)

/** The output the sound settings belong to: its id, the name to show and its kind. */
data class DetectedOutput(val id: String, val name: String, val kind: SoundOutputKind)

/**
 * Which device music plays on, and which settings it uses. Each Bluetooth device gets its own
 * settings by its name, so two pairs of headphones are tuned apart; wired and USB outputs share
 * one entry each, and the phone's own speaker has its own.
 */
object OutputRules {
    const val PHONE_ID = "phone"
    const val WIRED_ID = "wired"
    const val USB_ID = "usb"
    const val BLUETOOTH_ID_PREFIX = "bt:"
    const val OTHER_ID_PREFIX = "other:"

    /** The outputs every phone has; they can't be forgotten. */
    val fixedOutputIds = listOf(PHONE_ID, WIRED_ID, USB_ID)

    val phoneOutput = DetectedOutput(PHONE_ID, "", SoundOutputKind.PHONE_SPEAKER)

    private val phoneTypes = setOf(
        AudioDeviceInfo.TYPE_BUILTIN_SPEAKER,
        AudioDeviceInfo.TYPE_BUILTIN_SPEAKER_SAFE,
        AudioDeviceInfo.TYPE_BUILTIN_EARPIECE,
    )
    private val bluetoothTypes = setOf(
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
        AudioDeviceInfo.TYPE_BLE_HEADSET,
        AudioDeviceInfo.TYPE_BLE_SPEAKER,
        AudioDeviceInfo.TYPE_BLE_BROADCAST,
        AudioDeviceInfo.TYPE_HEARING_AID,
    )
    private val usbTypes = setOf(
        AudioDeviceInfo.TYPE_USB_HEADSET,
        AudioDeviceInfo.TYPE_USB_DEVICE,
        AudioDeviceInfo.TYPE_USB_ACCESSORY,
    )
    private val wiredTypes = setOf(
        AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
        AudioDeviceInfo.TYPE_LINE_ANALOG,
        AudioDeviceInfo.TYPE_LINE_DIGITAL,
        AudioDeviceInfo.TYPE_AUX_LINE,
    )

    /** Names for the "other" device types, used when a device has no product name. */
    private val otherTypeNames = mapOf(
        AudioDeviceInfo.TYPE_HDMI to "HDMI",
        AudioDeviceInfo.TYPE_HDMI_ARC to "HDMI ARC",
        AudioDeviceInfo.TYPE_HDMI_EARC to "HDMI eARC",
        AudioDeviceInfo.TYPE_BUS to "Bus",
        AudioDeviceInfo.TYPE_REMOTE_SUBMIX to "Remote submix",
        AudioDeviceInfo.TYPE_DOCK to "Dock",
        AudioDeviceInfo.TYPE_DOCK_ANALOG to "Analog dock",
        AudioDeviceInfo.TYPE_IP to "IP",
        AudioDeviceInfo.TYPE_BLUETOOTH_SCO to "Bluetooth call",
        AudioDeviceInfo.TYPE_TELEPHONY to "Telephony",
        AudioDeviceInfo.TYPE_MULTICHANNEL_GROUP to "Speaker group",
    )

    /** Used for a Bluetooth device that reports no name. */
    private const val UNNAMED_BLUETOOTH = "Bluetooth"

    /**
     * Used when Android can't say where media plays (it routes by priority itself): Bluetooth,
     * then USB, then wired, then the phone's speaker.
     */
    private val priority = listOf(bluetoothTypes, usbTypes, wiredTypes, phoneTypes)

    /** The device media plays on, guessed from all connected outputs; null when there are none. */
    fun routedByPriority(outputs: List<OutputDevice>): OutputDevice? {
        for (types in priority) outputs.firstOrNull { it.type in types }?.let { return it }
        return outputs.firstOrNull()
    }

    fun outputOf(device: OutputDevice): DetectedOutput {
        val name = device.productName.trim()
        return when (device.type) {
            in phoneTypes -> phoneOutput
            in wiredTypes -> DetectedOutput(WIRED_ID, "", SoundOutputKind.WIRED)
            in usbTypes -> DetectedOutput(USB_ID, "", SoundOutputKind.USB)
            in bluetoothTypes -> {
                val shownName = name.ifEmpty { UNNAMED_BLUETOOTH }
                DetectedOutput(BLUETOOTH_ID_PREFIX + shownName, shownName, SoundOutputKind.BLUETOOTH)
            }
            else -> {
                val shownName = name.ifEmpty { otherTypeNames[device.type] ?: "Type ${device.type}" }
                DetectedOutput(OTHER_ID_PREFIX + shownName, shownName, SoundOutputKind.OTHER)
            }
        }
    }

    fun isFixed(outputId: String): Boolean = outputId in fixedOutputIds
}
