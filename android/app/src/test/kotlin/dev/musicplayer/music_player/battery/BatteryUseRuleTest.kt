package dev.musicplayer.music_player.battery

import dev.musicplayer.music_player.bridge.BatteryUse
import org.junit.Assert.assertEquals
import org.junit.Test

class BatteryUseRuleTest {
    @Test
    fun androidsDefaultIsOptimised() {
        assertEquals(BatteryUse.OPTIMISED, BatteryUseRule.batteryUseOf(isBackgroundRestricted = false, isIgnoringOptimisations = false))
    }

    @Test
    fun exemptFromOptimisationIsUnrestricted() {
        assertEquals(BatteryUse.UNRESTRICTED, BatteryUseRule.batteryUseOf(isBackgroundRestricted = false, isIgnoringOptimisations = true))
    }

    @Test
    fun restrictedWinsOverEverythingElse() {
        assertEquals(BatteryUse.RESTRICTED, BatteryUseRule.batteryUseOf(isBackgroundRestricted = true, isIgnoringOptimisations = false))
        assertEquals(BatteryUse.RESTRICTED, BatteryUseRule.batteryUseOf(isBackgroundRestricted = true, isIgnoringOptimisations = null))
    }

    @Test
    fun olderAndroidWithoutTheRestrictedCheckStillReadsOptimisation() {
        assertEquals(BatteryUse.OPTIMISED, BatteryUseRule.batteryUseOf(isBackgroundRestricted = null, isIgnoringOptimisations = false))
    }

    @Test
    fun noAnswerIsUnknown() {
        assertEquals(BatteryUse.UNKNOWN, BatteryUseRule.batteryUseOf(isBackgroundRestricted = null, isIgnoringOptimisations = null))
        assertEquals(BatteryUse.UNKNOWN, BatteryUseRule.batteryUseOf(isBackgroundRestricted = false, isIgnoringOptimisations = null))
    }
}
