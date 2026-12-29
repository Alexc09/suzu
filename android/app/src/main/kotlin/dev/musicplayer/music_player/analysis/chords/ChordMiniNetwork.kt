package dev.musicplayer.music_player.analysis.chords

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtSession
import android.content.res.AssetManager
import dev.musicplayer.music_player.analysis.EssentiaModels
import dev.musicplayer.music_player.analysis.ModelThreads
import dev.musicplayer.music_player.analysis.ModelsMissingException
import dev.musicplayer.music_player.analysis.OrtTelemetryOff
import java.io.Closeable
import java.io.FileNotFoundException
import java.nio.FloatBuffer

/** ChordMini's BTC network under ONNX Runtime, from the app's assets (tool/chords/README.md says how to make the file). */
class ChordMiniNetwork(assets: AssetManager) : ChordNetwork, Closeable {
    private val env: ai.onnxruntime.OrtEnvironment
    private val options: OrtSession.SessionOptions
    private val session: OrtSession

    init {
        val model = try {
            assets.open("${EssentiaModels.MODELS_FOLDER}/$FILE").use { it.readBytes() }
        } catch (e: FileNotFoundException) {
            throw ModelsMissingException("Model file $FILE is not in the app's assets", e)
        }
        env = OrtTelemetryOff.environment()
        options = OrtSession.SessionOptions().apply {
            setIntraOpNumThreads(ModelThreads.of(THREADS))
            setInterOpNumThreads(1)
            // The memory is given back after each run instead of being kept for the next one.
            setCPUArenaAllocator(false)
            setMemoryPatternOptimization(false)
        }
        session = env.createSession(model, options)
    }

    override fun scores(window: FloatArray): FloatArray {
        val shape = longArrayOf(1, FastChords.WINDOW_FRAMES.toLong(), FastChords.FEATURE_BINS.toLong())
        return OnnxTensor.createTensor(env, FloatBuffer.wrap(window), shape).use { input ->
            session.run(mapOf(session.inputNames.first() to input)).use { result ->
                val values = (result.get(0) as OnnxTensor).floatBuffer
                FloatArray(values.remaining()).also { values.get(it) }
            }
        }
    }

    override fun close() {
        session.close()
        options.close()
    }

    private companion object {
        const val FILE = "chordmini-btc.onnx"

        /** So the music keeps playing; fewer on a phone with few cores. */
        const val THREADS = 2
    }
}
