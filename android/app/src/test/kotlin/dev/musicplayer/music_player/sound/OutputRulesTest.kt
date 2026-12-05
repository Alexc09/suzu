package dev.musicplayer.music_player.sound

import android.media.AudioDeviceInfo
import dev.musicplayer.music_player.bridge.SoundOutputKind
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class OutputRulesTest {
    private val speaker = OutputDevice(AudioDeviceInfo.TYPE_BUILTIN_SPEAKER, "Phone model")
    private val earpiece = OutputDevice(AudioDeviceInfo.TYPE_BUILTIN_EARPIECE, "Phone model")
    private val wired = OutputDevice(AudioDeviceInfo.TYPE_WIRED_HEADPHONES, "Headphones")
    private val usb = OutputDevice(AudioDeviceInfo.TYPE_USB_HEADSET, "USB-C DAC")
    private val buds = OutputDevice(AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, "Test Buds")
    private val hdmi = OutputDevice(AudioDeviceInfo.TYPE_HDMI, "")

    @Test
    fun `priority is Bluetooth, then USB, then wired, then the phone speaker`() {
        assertEquals(buds, OutputRules.routedByPriority(listOf(earpiece, speaker, wired, usb, buds)))
        assertEquals(usb, OutputRules.routedByPriority(listOf(speaker, wired, usb)))
        assertEquals(wired, OutputRules.routedByPriority(listOf(speaker, hdmi, wired)))
        assertEquals(earpiece, OutputRules.routedByPriority(listOf(earpiece, speaker, hdmi)))
        assertEquals(hdmi, OutputRules.routedByPriority(listOf(hdmi)))
        assertNull(OutputRules.routedByPriority(emptyList()))
    }

    @Test
    fun `every Bluetooth media type counts as Bluetooth`() {
        listOf(
            AudioDeviceInfo.TYPE_BLE_HEADSET,
            AudioDeviceInfo.TYPE_BLE_SPEAKER,
            AudioDeviceInfo.TYPE_BLE_BROADCAST,
            AudioDeviceInfo.TYPE_HEARING_AID,
        ).forEach { type ->
            val device = buds.copy(type = type)
            assertEquals(device, OutputRules.routedByPriority(listOf(speaker, wired, usb, device)))
            assertEquals(SoundOutputKind.BLUETOOTH, OutputRules.outputOf(OutputDevice(type, "X")).kind)
        }
    }

    @Test
    fun `outputs map to the settings they use`() {
        assertEquals(DetectedOutput("phone", "", SoundOutputKind.PHONE_SPEAKER), OutputRules.outputOf(speaker))
        assertEquals(DetectedOutput("phone", "", SoundOutputKind.PHONE_SPEAKER), OutputRules.outputOf(earpiece))
        assertEquals(DetectedOutput("wired", "", SoundOutputKind.WIRED), OutputRules.outputOf(wired))
        assertEquals(
            DetectedOutput("wired", "", SoundOutputKind.WIRED),
            OutputRules.outputOf(OutputDevice(AudioDeviceInfo.TYPE_LINE_DIGITAL, "")),
        )
        assertEquals(DetectedOutput("usb", "", SoundOutputKind.USB), OutputRules.outputOf(usb))
        assertEquals(DetectedOutput("bt:Test Buds", "Test Buds", SoundOutputKind.BLUETOOTH), OutputRules.outputOf(buds))
        assertEquals(DetectedOutput("other:HDMI", "HDMI", SoundOutputKind.OTHER), OutputRules.outputOf(hdmi))
        assertEquals(
            DetectedOutput("other:Car display", "Car display", SoundOutputKind.OTHER),
            OutputRules.outputOf(OutputDevice(AudioDeviceInfo.TYPE_BUS, " Car display ")),
        )
        assertEquals("other:Type 99", OutputRules.outputOf(OutputDevice(99, "")).id)
        assertEquals("bt:Bluetooth", OutputRules.outputOf(buds.copy(productName = "")).id)
    }

    @Test
    fun `two Bluetooth devices get separate settings`() {
        val other = OutputRules.outputOf(buds.copy(productName = "Car Kit"))
        assertEquals("bt:Car Kit", other.id)
        check(other.id != OutputRules.outputOf(buds).id)
    }
}
