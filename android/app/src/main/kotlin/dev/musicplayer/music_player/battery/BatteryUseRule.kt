package dev.musicplayer.music_player.battery

import dev.musicplayer.music_player.bridge.BatteryUse

/**
 * Picks the battery state to show from what Android reports. Pure, so the rule is unit tested.
 *
 * - `ActivityManager.isBackgroundRestricted()` (Android 9+) is true when the user chose
 *   "Restricted": Android then stops the app's background work, music included. It wins.
 * - `PowerManager.isIgnoringBatteryOptimizations()` (Android 6+) is true for "Unrestricted"
 *   (Android 12+) or "Don't optimise" (older versions); false is Android's default, "Optimised".
 * - A null means Android could not tell us (an older version or a failed call).
 *
 * Maker-specific savers (Xiaomi's "Battery saver", Samsung's "Sleeping apps") are not reported
 * by Android at all; the helper's per-maker steps cover them.
 */
object BatteryUseRule {
    fun batteryUseOf(isBackgroundRestricted: Boolean?, isIgnoringOptimisations: Boolean?): BatteryUse =
        when {
            isBackgroundRestricted == true -> BatteryUse.RESTRICTED
            isIgnoringOptimisations == true -> BatteryUse.UNRESTRICTED
            isIgnoringOptimisations == false -> BatteryUse.OPTIMISED
            else -> BatteryUse.UNKNOWN
        }
}
