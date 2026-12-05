package dev.musicplayer.music_player.analysis

import android.content.res.AssetManager
import java.io.Closeable

/** Whisper's language code (ISO 639-1, e.g. "ja") and its probability 0–1. */
data class LanguageGuess(val code: String, val probability: Double)

/** Guesses the sung language of a 16 kHz clip. */
interface LanguageDetector : Closeable {
    /** Which detector made the guess; saved with each song. 0 means there is no detector. */
    val version: Int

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

    override fun detect(clip16k: FloatArray): LanguageGuess? {
        if (handle == 0L) {
            handle = WhisperNative.open(assets, "${EssentiaModels.MODELS_FOLDER}/$MODEL_FILE")
            if (handle == 0L) throw ModelsMissingException("The Whisper model could not be loaded")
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

    fun middle(audio16k: FloatArray): FloatArray {
        val mid = audio16k.size / 2
        val half = HALF_SECONDS * LinearResampler.OUTPUT_RATE
        return audio16k.copyOfRange(maxOf(0, mid - half), minOf(audio16k.size, mid + half))
    }
}
