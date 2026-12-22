package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.sound.FloatSilenceSkippingAudioProcessor as SilenceStep
import kotlin.math.pow
import kotlin.math.roundToInt

/** What "Skip silence" takes for silence. */
object SkippedSilence {
    /**
     * A quiet part is silence while no sample is louder than this. Soft music must stay: a quiet
     * recording has its peaks at about -30 to -50 dBFS, a fade-out is hardly heard under -60. Digital
     * silence, dither and a clean recording's own noise are lower. (Media3's own value is -30 dBFS.)
     */
    const val PEAK_DBFS = -60.0

    /** [PEAK_DBFS] in 16-bit steps; the silence step scales it for float sound. */
    private val peakLevel = (32_768 * 10.0.pow(PEAK_DBFS / 20)).roundToInt().toShort()

    fun newProcessor() = SilenceStep(
        SilenceStep.DEFAULT_MINIMUM_SILENCE_DURATION_US,
        SilenceStep.DEFAULT_SILENCE_RETENTION_RATIO,
        SilenceStep.DEFAULT_MAX_SILENCE_TO_KEEP_DURATION_US,
        SilenceStep.DEFAULT_MIN_VOLUME_TO_KEEP_PERCENTAGE,
        peakLevel,
    )
}
