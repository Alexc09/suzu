package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.EqFilter
import dev.musicplayer.music_player.bridge.OutputSound

/**
 * What the sound processor should do, worked out once from one output's settings and then shared
 * read-only with the audio thread. It holds no sample rate: the processor designs the filters for
 * the stream it plays.
 */
data class SoundChainSpec(
    /** Filters in running order; empty when the equalizer is off. */
    val filters: List<EqFilter>,
    /** 0 when the equalizer is off: the sound is then unchanged. */
    val preampDb: Double,
    val isLevellingOn: Boolean,
    val targetLufs: Double,
    /** Only with levelling on: the target decides what is a loud part. */
    val isSofteningOn: Boolean,
) {
    companion object {
        /** Sound as it is: no filters, no preamp, no levelling. */
        val UNCHANGED = SoundChainSpec(
            filters = emptyList(),
            preampDb = 0.0,
            isLevellingOn = false,
            targetLufs = DefaultOutputSounds.DEFAULT_TARGET_LUFS,
            isSofteningOn = false,
        )

        fun of(sound: OutputSound): SoundChainSpec {
            val isSofteningOn = sound.isLevellingOn && sound.isSofteningOn
            if (!sound.isEqOn) {
                return UNCHANGED.copy(isLevellingOn = sound.isLevellingOn, targetLufs = sound.targetLufs, isSofteningOn = isSofteningOn)
            }
            val filters = EqCurve.filtersOf(sound)
            return SoundChainSpec(
                filters = filters,
                preampDb = EqCurve.preampDbOf(sound, filters),
                isLevellingOn = sound.isLevellingOn,
                targetLufs = sound.targetLufs,
                isSofteningOn = isSofteningOn,
            )
        }
    }
}
