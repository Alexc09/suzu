package dev.musicplayer.music_player.analysis

import android.content.res.AssetManager
import java.io.Closeable

/** Whisper's language code (ISO 639-1, e.g. "ja") and its probability 0–1. */
data class LanguageGuess(val code: String, val probability: Double)

/** Guesses the sung language of a 16 kHz clip. */
interface LanguageDetector : Closeable {
    /** Which detector made the guess; saved with each song. 0 means there is no detector. */
    val version: Int

    /** Time spent loading the model so far; not part of any song's own time. */
    val loadNs: Long get() = 0L

    /** [clip16k] is mono at 16 kHz, at most 30 s. Null when the detector fails on it. */
    fun detect(clip16k: FloatArray): LanguageGuess?
}

/** The Whisper model is not in the app's assets: languages stay empty ("not known"). */
object NoLanguageDetector : LanguageDetector {
    override val version = 0
    override fun detect(clip16k: FloatArray): LanguageGuess? = null
    override fun close() {}
}

/**
 * Whisper base (q5_1, about 60 MB) through whisper.cpp: language detection only, no
 * transcription. The model loads on the first [detect], so a run that never needs it costs nothing.
 */
class WhisperLanguageDetector(private val assets: AssetManager, private val threads: Int) : LanguageDetector {
    private var handle = 0L

    override val version = VERSION

    override var loadNs = 0L
        private set

    override fun detect(clip16k: FloatArray): LanguageGuess? {
        if (handle == 0L) {
            val started = System.nanoTime()
            handle = WhisperNative.open(assets, "${EssentiaModels.MODELS_FOLDER}/$MODEL_FILE")
            if (handle == 0L) throw ModelsMissingException("The Whisper model could not be loaded")
            loadNs += System.nanoTime() - started
        }
        val probability = FloatArray(1)
        val code = WhisperNative.detect(handle, clip16k, threads, probability) ?: return null
        return LanguageGuess(code, probability[0].toDouble())
    }

    override fun close() {
        if (handle != 0L) WhisperNative.close(handle)
        handle = 0L
    }

    companion object {
        /** Bump when the model or the clip rule changes: songs are then worked out again. */
        const val VERSION = 1
        const val MODEL_FILE = "ggml-base-q5_1.bin"

        /** The Whisper detector when its model is bundled, otherwise [NoLanguageDetector]. */
        fun createIfBundled(assets: AssetManager, threads: Int): LanguageDetector =
            if (isBundled(assets)) WhisperLanguageDetector(assets, threads) else NoLanguageDetector

        fun isBundled(assets: AssetManager): Boolean =
            assets.list(EssentiaModels.MODELS_FOLDER)?.contains(MODEL_FILE) == true
    }
}

/** The clip Whisper hears, cut exactly as tag.py cuts it: the middle 30 s of the 16 kHz audio. */
object LanguageClip {
    private const val HALF_SECONDS = 15
    private const val HALF = HALF_SECONDS * LinearResampler.OUTPUT_RATE

    fun middle(audio16k: FloatArray): FloatArray {
        val total = audio16k.size.toLong()
        return audio16k.copyOfRange(fromOf(total).toInt(), toOf(total).toInt())
    }

    private fun fromOf(total: Long) = maxOf(0L, total / 2 - HALF)
    private fun toOf(total: Long) = minOf(total, total / 2 + HALF)

    /**
     * Keeps, as the 16 kHz audio streams in, only the samples around the middle of a song of
     * [expectedTotal] samples (null: unknown), with a margin of [marginSeconds] on each side in
     * case the declared length is a little off. [clip] then cuts the same clip as [middle] would
     * from the whole song, or gives null when the real middle fell outside what was kept (the
     * caller then decodes again, now knowing the length).
     */
    class Keeper(expectedTotal: Long?, marginSeconds: Int = 60) : FloatSink {
        private val margin = marginSeconds.toLong() * LinearResampler.OUTPUT_RATE
        private val keepFrom = expectedTotal?.let { maxOf(0L, fromOf(it) - margin) } ?: Long.MAX_VALUE
        private val keepTo = expectedTotal?.let { toOf(it) + margin } ?: Long.MAX_VALUE
        private val kept = FloatArrayBuilder(if (expectedTotal == null) 1 else (keepTo - keepFrom).toInt())
        private var received = 0L

        override fun accept(samples: FloatArray, count: Int) {
            val from = maxOf(keepFrom - received, 0L)
            val to = minOf(keepTo - received, count.toLong())
            if (to > from) {
                val slice = if (from == 0L) samples else samples.copyOfRange(from.toInt(), to.toInt())
                kept.addAll(slice, (to - from).toInt())
            }
            received += count
        }

        /** The middle 30 s of the [received][accept] audio, or null when it was not all kept. */
        fun clip(): FloatArray? {
            val from = fromOf(received)
            val to = toOf(received)
            if (from < keepFrom || to > keepFrom + kept.size) return null
            return kept.copyRange((from - keepFrom).toInt(), (to - keepFrom).toInt())
        }
    }
}
