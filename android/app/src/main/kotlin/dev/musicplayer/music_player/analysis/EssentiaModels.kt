package dev.musicplayer.music_player.analysis

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtEnvironment
import ai.onnxruntime.OrtSession
import android.content.res.AssetManager
import org.json.JSONObject
import java.io.Closeable
import java.io.FileNotFoundException
import java.nio.FloatBuffer

/** A model file is missing from the app's assets (they are not in git; see AGENTS.md). */
class ModelsMissingException(message: String, cause: Throwable? = null) : Exception(message, cause)

/** One classification head that runs on EffNet's per-patch embeddings. */
enum class Head(val modelName: String) {
    STYLES("genre_discogs400"),
    VOICE("voice_instrumental"),
    DANCEABILITY("danceability"),
    HAPPY("mood_happy"),
    SAD("mood_sad"),
    RELAXED("mood_relaxed"),
    AGGRESSIVE("mood_aggressive"),
    PARTY("mood_party"),
    ACOUSTIC("mood_acoustic"),
    ELECTRONIC("mood_electronic"),
    INSTRUMENTS("mtg_jamendo_instrument"),
}

/**
 * Discogs-EffNet and its heads under ONNX Runtime (CPU), loaded from the app's assets
 * (`assets/models/<name>-discogs-effnet-1.onnx` and the matching `.json` with the class names).
 * Essentia's models are CC BY-NC-SA 4.0. Not thread-safe across calls: use one analysis at a time.
 */
class EssentiaModels(
    assets: AssetManager,
    /** CPU threads for one model run; the background job uses fewer, to leave room for playback. */
    intraOpThreads: Int = INTRA_OP_THREADS,
) : Closeable {
    private val env = OrtEnvironment.getEnvironment()
    private val options = OrtSession.SessionOptions().apply {
        setIntraOpNumThreads(intraOpThreads)
        setInterOpNumThreads(1)
        setOptimizationLevel(OrtSession.SessionOptions.OptLevel.ALL_OPT)
    }
    private val effnet: OrtSession = session(assets, EFFNET_FILE)
    private val effnetInput = effnet.inputNames.first()
    private val heads: Map<Head, OrtSession> = Head.entries.associateWith { session(assets, headFile(it, ONNX)) }

    /** Each head's class names, in output order. */
    val classes: Map<Head, List<String>> = Head.entries.associateWith { readClasses(assets, it) }

    /** EffNet's 1,280-value embedding for every patch: [patchCount] × 1280, row-major. */
    fun embed(mel: FloatArray, patchStarts: IntArray): FloatArray {
        val out = FloatArray(patchStarts.size * EMBEDDING_SIZE)
        val patchValues = MelPatches.PATCH_FRAMES * MelSpectrogram.BANDS
        var done = 0
        while (done < patchStarts.size) {
            val batch = minOf(BATCH_SIZE, patchStarts.size - done)
            val input = FloatBuffer.allocate(batch * patchValues)
            for (p in 0 until batch) input.put(mel, patchStarts[done + p] * MelSpectrogram.BANDS, patchValues)
            input.rewind()
            val shape = longArrayOf(batch.toLong(), MelPatches.PATCH_FRAMES.toLong(), MelSpectrogram.BANDS.toLong())
            OnnxTensor.createTensor(env, input, shape).use { tensor ->
                effnet.run(mapOf(effnetInput to tensor), setOf(EFFNET_EMBEDDINGS)).use { result ->
                    val values = (result.get(EFFNET_EMBEDDINGS).get() as OnnxTensor).floatBuffer
                    values.get(out, done * EMBEDDING_SIZE, batch * EMBEDDING_SIZE)
                }
            }
            done += batch
        }
        return out
    }

    /** Runs every head on every patch embedding and averages each head's output over the patches. */
    fun classify(patchEmbeddings: FloatArray, patchCount: Int): Map<Head, DoubleArray> {
        val shape = longArrayOf(patchCount.toLong(), EMBEDDING_SIZE.toLong())
        return OnnxTensor.createTensor(env, FloatBuffer.wrap(patchEmbeddings), shape).use { tensor ->
            heads.mapValues { (head, session) ->
                session.run(mapOf(session.inputNames.first() to tensor)).use { result ->
                    val values = (result.get(0) as OnnxTensor).floatBuffer
                    val classCount = classes.getValue(head).size
                    check(values.remaining() == patchCount * classCount) { "${head.modelName} gave ${values.remaining()} values" }
                    val mean = DoubleArray(classCount)
                    for (i in 0 until patchCount * classCount) mean[i % classCount] += values.get(i).toDouble()
                    for (c in mean.indices) mean[c] /= patchCount
                    mean
                }
            }
        }
    }

    override fun close() {
        effnet.close()
        heads.values.forEach { it.close() }
        options.close()
    }

    private fun session(assets: AssetManager, file: String): OrtSession =
        env.createSession(readAsset(assets, file), options)

    private fun readClasses(assets: AssetManager, head: Head): List<String> {
        val json = JSONObject(String(readAsset(assets, headFile(head, JSON)), Charsets.UTF_8))
        val array = json.getJSONArray(CLASSES_KEY)
        return List(array.length()) { array.getString(it) }
    }

    private fun readAsset(assets: AssetManager, file: String): ByteArray =
        try {
            assets.open("$MODELS_FOLDER/$file").use { it.readBytes() }
        } catch (e: FileNotFoundException) {
            throw ModelsMissingException("Model file $MODELS_FOLDER/$file is not in the app's assets", e)
        }

    companion object {
        const val EMBEDDING_SIZE = 1280
        const val MODELS_FOLDER = "models"
        private const val EFFNET_FILE = "discogs-effnet-bsdynamic-1.onnx"
        private const val EFFNET_EMBEDDINGS = "embeddings"
        private const val HEAD_SUFFIX = "-discogs-effnet-1"
        private const val ONNX = ".onnx"
        private const val JSON = ".json"
        private const val CLASSES_KEY = "classes"

        /** Patches per EffNet run; bounds the memory ONNX Runtime needs for one run. */
        private const val BATCH_SIZE = 16

        /** CPU threads for one model run when Flutter asks for one song. */
        private const val INTRA_OP_THREADS = 4

        private fun headFile(head: Head, extension: String) = head.modelName + HEAD_SUFFIX + extension
    }
}
