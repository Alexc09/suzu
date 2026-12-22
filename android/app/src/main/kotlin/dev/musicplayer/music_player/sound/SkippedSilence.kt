package dev.musicplayer.music_player.sound

import kotlin.math.pow
import kotlin.math.roundToInt

/**
 * What "Skip silence" takes for silence, and how much of it stays. All times are times in the song: the
 * silence step runs before the speed step, so at speed 2 they last half as long on the clock, and the
 * shortest silence is the same part of the song at every speed. When it is skipped is in
 * [EdgeSilenceRule][dev.musicplayer.music_player.playback.EdgeSilenceRule].
 */
object SkippedSilence {
    /**
     * A quiet part is silence while no sample is louder than this. Soft music must stay: a quiet
     * recording has its peaks at about -30 to -50 dBFS, a fade-out is hardly heard under -60. Digital
     * silence, dither and a clean recording's own noise are lower. (Media3's own value is -30 dBFS.)
     */
    const val PEAK_DBFS = -60.0

    /**
     * Shorter quiet parts stay whole, so the rests between notes keep the rhythm. (Media3's own value
     * is 0.1 s.) The step holds a quiet part back until it is this long, so the decoder has to be ahead
     * by this much: far longer would risk a gap in the sound.
     */
    const val MIN_MS = 1_000L

    /**
     * What stays of every longer one: as much as of the shortest, so a silence of 1.1 s is not left
     * shorter than one of 0.9 s, and never less than [MIN_MS] is heard. Half of it is the silence's
     * start and half its end; what lies between is skipped in steps of [STEP_MS].
     */
    const val KEPT_MS = MIN_MS

    /** The step looks at a silence half a [MIN_MS] at a time, so the position runs ahead by this much at once. */
    const val STEP_MS = MIN_MS / 2

    /** [PEAK_DBFS] in 16-bit steps; the silence step scales it for float sound. */
    private val peakLevel = (32_768 * 10.0.pow(PEAK_DBFS / 20)).roundToInt().toShort()

    fun newProcessor() = FloatSilenceSkippingAudioProcessor(
        MIN_MS * 1_000,
        /* silenceRetentionRatio= */ 0f, // Only the two halves of KEPT_MS stay.
        KEPT_MS * 1_000,
        FloatSilenceSkippingAudioProcessor.DEFAULT_MIN_VOLUME_TO_KEEP_PERCENTAGE,
        peakLevel,
    )
}
