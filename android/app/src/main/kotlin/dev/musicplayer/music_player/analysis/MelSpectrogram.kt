package dev.musicplayer.music_player.analysis

import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.floor
import kotlin.math.ln
import kotlin.math.log10
import kotlin.math.min

/**
 * Essentia's `TensorflowInputMusiCNN` log-mel front-end for Discogs-EffNet, on 16 kHz mono audio.
 * Every constant follows music-lora research/on-phone-tagging/frontend.py, which matches Essentia
 * 2.1b6 to max 6.1e-05:
 * - frames of 512 samples, hop 256, frame k centred on sample 256·k with zero padding at both ends;
 * - symmetric Hann window, power spectrum (257 bins);
 * - 96 Slaney-mel triangles from 0 to 8000 Hz, weighted in Hz, each divided by its half-width;
 * - log10(1 + 10000 · band energy).
 */
object MelSpectrogram {
    const val SAMPLE_RATE = 16_000
    const val FRAME_SIZE = 512
    const val HOP_SIZE = 256
    const val BANDS = 96
    private const val BINS = FRAME_SIZE / 2 + 1
    private const val LOG_SCALE = 10_000.0
    private const val SLANEY_LINEAR_LIMIT_HZ = 1000.0
    private const val SLANEY_LINEAR_LIMIT_MEL = 15.0
    // Below 1 kHz Slaney's scale is linear (3 mels per 200 Hz), above it logarithmic.
    private val SLANEY_LOG_STEP = ln(6.4) / 27.0

    private val window = FloatArray(FRAME_SIZE) { i ->
        (0.5 - 0.5 * cos(2.0 * Math.PI * i / (FRAME_SIZE - 1.0))).toFloat()
    }
    private val filters = melFilters()
    private val fft = RealFft(FRAME_SIZE)

    /** Number of frames Essentia's FrameCutter makes for [sampleCount] samples. */
    fun frameCount(sampleCount: Int): Int = ceil(sampleCount / HOP_SIZE.toDouble()).toInt() + 1

    /** [frameCount] for a stream of any length. */
    fun frameCount(sampleCount: Long): Long = (sampleCount + HOP_SIZE - 1) / HOP_SIZE + 1

    /** Log-mel bands, frame by frame: [frameCount] × [BANDS] values, row-major. */
    fun compute(audio: FloatArray): FloatArray {
        val frames = frameCount(audio.size)
        val out = FloatArray(frames * BANDS)
        val frame = DoubleArray(FRAME_SIZE)
        val power = DoubleArray(BINS)
        for (k in 0 until frames) {
            val start = k * HOP_SIZE - FRAME_SIZE / 2
            for (j in 0 until FRAME_SIZE) {
                val i = start + j
                val sample = if (i in audio.indices) audio[i] else 0f
                frame[j] = (sample * window[j]).toDouble()
            }
            bandsOf(frame, power, out, k * BANDS)
        }
        return out
    }

    /** Writes the log-mel bands of one windowed [frame] to [out] at [offset]. */
    private fun bandsOf(frame: DoubleArray, power: DoubleArray, out: FloatArray, offset: Int) {
        fft.powerSpectrum(frame, power)
        for (band in 0 until BANDS) {
            val filter = filters[band]
            var energy = 0.0
            for (w in filter.weights.indices) energy += power[filter.firstBin + w] * filter.weights[w]
            out[offset + band] = log10(1.0 + LOG_SCALE * energy).toFloat()
        }
    }

    /**
     * [compute] as the 16 kHz audio streams in ([accept] chunks, then [finish]): it keeps only the
     * last frame's samples and hands each frame's bands to [frames] as soon as the frame is ready,
     * so neither the song's 16 kHz audio nor its log-mel is ever held. Gives exactly [compute]'s
     * values, frame by frame.
     */
    class Stream(private val frames: MelFrameSink) : FloatSink {
        // Samples from index [bufferStart] on, enough for the next frame.
        private var buffer = FloatArray(FRAME_SIZE * 4)
        private var buffered = 0
        private var bufferStart = 0L
        private var received = 0L
        private var nextFrame = 0L
        private val frame = DoubleArray(FRAME_SIZE)
        private val power = DoubleArray(BINS)
        private val row = FloatArray(BANDS)

        /** 16 kHz samples received so far. */
        val sampleCount: Long get() = received

        override fun accept(samples: FloatArray, count: Int) {
            if (buffered + count > buffer.size) {
                val keepFrom = (frameStart(nextFrame) - bufferStart).coerceIn(0L, buffered.toLong()).toInt()
                System.arraycopy(buffer, keepFrom, buffer, 0, buffered - keepFrom)
                buffered -= keepFrom
                bufferStart += keepFrom
                if (buffered + count > buffer.size) buffer = buffer.copyOf(maxOf(buffer.size * 2, buffered + count))
            }
            System.arraycopy(samples, 0, buffer, buffered, count)
            buffered += count
            received += count
            // A frame is ready once its last sample has arrived.
            while (frameStart(nextFrame) + FRAME_SIZE <= received) addFrame(total = null)
        }

        /** Sends the last frames ([frameCount] of the samples received in all). Call once, after the last chunk. */
        fun finish() {
            val total = frameCount(received)
            while (nextFrame < total) addFrame(total = received)
        }

        private fun frameStart(k: Long) = k * HOP_SIZE - FRAME_SIZE / 2

        private fun addFrame(total: Long?) {
            val start = frameStart(nextFrame)
            for (j in 0 until FRAME_SIZE) {
                val i = start + j
                val sample = if (i < 0 || (total != null && i >= total)) 0f else buffer[(i - bufferStart).toInt()]
                frame[j] = (sample * window[j]).toDouble()
            }
            bandsOf(frame, power, row, 0)
            nextFrame++
            frames.accept(row)
        }
    }

    private class MelFilter(val firstBin: Int, val weights: DoubleArray)

    /** MelBands(inputSize=257, numberBands=96, sampleRate=16000, highFrequencyBound=8000, slaneyMel, linear weighting, unit_tri). */
    private fun melFilters(): List<MelFilter> {
        // Mel edges step linearly, accumulated in float32 as Essentia does.
        val low = hzToMel(0.0).toFloat()
        val high = hzToMel(SAMPLE_RATE / 2.0).toFloat()
        val increment = (high - low) / (BANDS + 1).toFloat()
        val edgesHz = DoubleArray(BANDS + 2)
        var mel = low
        for (i in edgesHz.indices) {
            edgesHz[i] = melToHz(mel.toDouble()).toFloat().toDouble()
            mel += increment
        }
        val binHz = (SAMPLE_RATE / 2.0) / (BINS - 1)
        return List(BANDS) { band ->
            val left = edgesHz[band]
            val centre = edgesHz[band + 1]
            val right = edgesHz[band + 2]
            val rise = centre - left
            val fall = right - centre
            val first = ceil(left / binHz).toInt()
            val last = min(floor(right / binHz).toInt(), BINS - 1)
            val halfWidth = (rise + fall) / 2.0
            val weights = DoubleArray(maxOf(last - first + 1, 0)) { w ->
                val hz = (first + w) * binHz
                val weight = if (hz < centre) (hz - left) / rise else (right - hz) / fall
                (weight / halfWidth).toFloat().toDouble()
            }
            MelFilter(first, weights)
        }
    }

    private fun hzToMel(hz: Double): Double =
        if (hz < SLANEY_LINEAR_LIMIT_HZ) hz * 3.0 / 200.0
        else SLANEY_LINEAR_LIMIT_MEL + ln(hz / SLANEY_LINEAR_LIMIT_HZ) / SLANEY_LOG_STEP

    private fun melToHz(mel: Double): Double =
        if (mel < SLANEY_LINEAR_LIMIT_MEL) mel / (3.0 / 200.0)
        else SLANEY_LINEAR_LIMIT_HZ * exp((mel - SLANEY_LINEAR_LIMIT_MEL) * SLANEY_LOG_STEP)
}

/** Takes the log-mel bands of one frame at a time ([MelSpectrogram.BANDS] values, reused after the call). */
fun interface MelFrameSink {
    fun accept(row: FloatArray)
}

/** EffNet's input patches: 128 frames, hop 62; the last incomplete patch is dropped. */
object MelPatches {
    const val PATCH_FRAMES = 128
    const val PATCH_HOP = 62

    /** Start frame of each patch. Empty when the song is shorter than one patch (about 2 s). */
    fun starts(frameCount: Int): IntArray =
        if (frameCount < PATCH_FRAMES) IntArray(0)
        else IntArray((frameCount - PATCH_FRAMES) / PATCH_HOP + 1) { it * PATCH_HOP }
}
