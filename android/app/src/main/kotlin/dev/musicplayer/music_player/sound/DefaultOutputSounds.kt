package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqPoint
import dev.musicplayer.music_player.bridge.OutputSound

/**
 * The settings an output starts with before the user changes anything (design tonal-sound.js
 * `defaults` and `connectNew`).
 */
object DefaultOutputSounds {
    /** "Normal" on the loudness target choice (−18 Quiet, −14 Normal, −11 Loud). */
    const val DEFAULT_TARGET_LUFS = -14.0

    const val FLAT_PRESET = "flat"
    const val VOCAL_PRESET = "vocal"

    /** The design's "Vocal" preset: a little less mud, a little more presence. */
    val vocalPoints = listOf(
        EqPoint(frequencyHz = 200.0, gainDb = -2.0, q = 0.9),
        EqPoint(frequencyHz = 1800.0, gainDb = 2.5, q = 1.0),
        EqPoint(frequencyHz = 4000.0, gainDb = 3.0, q = 1.2),
    )

    /** Equalizer on with nothing changed, no AutoEq, levelling on (user 2026-12-06: on for every output). */
    val flat = OutputSound(
        isEqOn = true,
        preset = FLAT_PRESET,
        bassDb = 0.0,
        trebleDb = 0.0,
        points = emptyList(),
        isPreampAuto = true,
        preampDb = 0.0,
        autoEqId = null,
        autoEqFilters = emptyList(),
        isLevellingOn = true,
        targetLufs = DEFAULT_TARGET_LUFS,
        isSofteningOn = false,
    )

    /**
     * Every output has levelling on. Phone speaker: Vocal (small speakers lose the voice first).
     * Wired: flat.
     * USB: equalizer off (a USB DAC is often chosen for its own sound). A Bluetooth or other
     * device seen for the first time: flat, its own settings, not a copy of another output's
     * curve, which was tuned for different hardware.
     */
    fun forOutput(outputId: String): OutputSound = when (outputId) {
        OutputRules.PHONE_ID -> flat.copy(preset = VOCAL_PRESET, points = vocalPoints)
        OutputRules.USB_ID -> flat.copy(isEqOn = false)
        else -> flat
    }
}
