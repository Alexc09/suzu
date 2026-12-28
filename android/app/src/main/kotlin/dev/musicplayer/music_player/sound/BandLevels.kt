package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.analysis.RealFft
import kotlin.math.PI
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.log10
import kotlin.math.log2
import kotlin.math.pow

/** How loud each band of [SoundLevelsConfig] is in a short piece of sound, 0 to 1. One thread only. */
class BandLevels(val sampleRateHz: Int) {
    private val fft = RealFft(WINDOW_SIZE)
    private val hann = DoubleArray(WINDOW_SIZE) { 0.5 - 0.5 * cos(2 * PI * it / WINDOW_SIZE) }
    private val windowed = DoubleArray(WINDOW_SIZE)
    private val power = DoubleArray(WINDOW_SIZE / 2 + 1)

    /** Band b has the FFT's lines from [firstLines]\[b] up to, without, [firstLines]\[b + 1]. */
    private val firstLines = IntArray(SoundLevelsConfig.BAND_COUNT + 1) { band ->
        val line = ceil(edgeHz(band.toDouble()) * WINDOW_SIZE / sampleRateHz).toInt()
        minOf(line, power.size)
    }
    private val tiltDb = DoubleArray(SoundLevelsConfig.BAND_COUNT) { band ->
        SoundLevelsConfig.TILT_DB_PER_OCTAVE * log2(edgeHz(band + 0.5) / SoundLevelsConfig.TILT_MIDDLE_HZ)
    }

    /** [sound]: [WINDOW_SIZE] samples; [volume] counts as if it were in them. */
    fun of(sound: DoubleArray, volume: Float = 1f): DoubleArray {
        for (i in windowed.indices) windowed[i] = sound[i] * hann[i] * volume
        fft.powerSpectrum(windowed, power)
        return DoubleArray(SoundLevelsConfig.BAND_COUNT, ::levelOf)
    }

    private fun levelOf(band: Int): Double {
        var sum = 0.0
        for (line in firstLines[band] until firstLines[band + 1]) sum += power[line]
        val db = 10 * log10(sum / FULL_SCALE_TONE_POWER) + tiltDb[band]
        val range = SoundLevelsConfig.FULL_DB - SoundLevelsConfig.EMPTY_DB
        return ((db - SoundLevelsConfig.EMPTY_DB) / range).coerceIn(0.0, 1.0)
    }

    companion object {
        /** 85 ms at 48 kHz, of which the middle 40 count most: enough to tell the two lowest bands apart. */
        const val WINDOW_SIZE = 4096

        /** A tone's lines after the Hann window: (N/4)² for the middle one and a quarter of that on either side. */
        private const val FULL_SCALE_TONE_POWER = 1.5 * (WINDOW_SIZE / 4.0) * (WINDOW_SIZE / 4.0)

        /** The lower edge of a band; [band] + 0.5 is its middle. */
        fun edgeHz(band: Double): Double = SoundLevelsConfig.LOWEST_HZ *
            (SoundLevelsConfig.HIGHEST_HZ / SoundLevelsConfig.LOWEST_HZ).pow(band / SoundLevelsConfig.BAND_COUNT)
    }
}
