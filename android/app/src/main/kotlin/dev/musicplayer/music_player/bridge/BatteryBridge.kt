package dev.musicplayer.music_player.bridge

import android.os.Build
import dev.musicplayer.music_player.battery.BatterySettingsOpener
import dev.musicplayer.music_player.battery.BatteryUseReader

/** Flutter's battery helper calls: the battery state, the phone's maker, the settings screen. */
class BatteryBridge(
    private val reader: BatteryUseReader,
    private val opener: BatterySettingsOpener,
) : BatteryHostApi {
    override fun getBatteryHelperInfo(): BatteryHelperInfo =
        BatteryHelperInfo(batteryUse = reader.read(), manufacturer = Build.MANUFACTURER.orEmpty())

    override suspend fun openBatterySettings() = opener.open()
}
