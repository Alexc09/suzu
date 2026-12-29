package dev.musicplayer.music_player.analysis.chords

import ai.onnxruntime.OnnxTensor
import ai.onnxruntime.OrtSession
import android.content.res.AssetManager
import dev.musicplayer.music_player.analysis.EssentiaModels
import dev.musicplayer.music_player.analysis.ModelThreads
import dev.musicplayer.music_player.analysis.ModelsMissingException
import dev.musicplayer.music_player.analysis.OrtTelemetryOff
import java.io.Closeable
import java.io.FileInputStream
import java.io.FileNotFoundException
import java.nio.ByteBuffer
import java.nio.FloatBuffer
import java.nio.channels.FileChannel

/** What the detailed chords need besides the sound. */
interface DetailedModel {
    /** Reads the decoder's tables; throws [ModelsMissingException] when they or the network are not in the app. */
    fun tables(): TsumugiTables

    /** About 70 MB while it is open, and 0.8 GB while it listens. Close it when it is [Closeable]. */
    fun openNetwork(): DetailedNetwork
}

/** Tsumugi's two files in the app's assets (tool/chords/README.md says how to make them). */
class TsumugiAssets(private val assets: AssetManager) : DetailedModel {
    override fun tables(): TsumugiTables = orMissing {
        assets.openFd(NETWORK_FILE).close()
        TsumugiTables.read(assets.open(TABLES_FILE).use { it.readBytes() })
    }

    override fun openNetwork(): DetailedNetwork = orMissing {
        assets.openFd(NETWORK_FILE).use { file ->
            FileInputStream(file.fileDescriptor).channel.use { channel ->
                // Read straight from the APK (build.gradle.kts keeps it uncompressed there): no copy in the app's heap.
                TsumugiNetwork(channel.map(FileChannel.MapMode.READ_ONLY, file.startOffset, file.length))
            }
        }
    }

    private fun <T> orMissing(open: () -> T): T = try {
        open()
    } catch (e: FileNotFoundException) {
        throw ModelsMissingException("The files for detailed chords are not in the app's assets", e)
    }

    private companion object {
        const val NETWORK_FILE = "${EssentiaModels.MODELS_FOLDER}/tsumugi-chords.onnx"
        const val TABLES_FILE = "${EssentiaModels.MODELS_FOLDER}/tsumugi-tables.bin"
    }
}

/** Tsumugi's network under ONNX Runtime. The step from sound to spectrum is in the file too. */
private class TsumugiNetwork(model: ByteBuffer) : DetailedNetwork, Closeable {
    private val env = OrtTelemetryOff.environment()
    private val options = OrtSession.SessionOptions().apply {
        setIntraOpNumThreads(ModelThreads.of(THREADS))
        setInterOpNumThreads(1)
        // Both must stay off: with them one window takes 1.4 GB instead of 0.8, and Android closes other apps.
        setCPUArenaAllocator(false)
        setMemoryPatternOptimization(false)
    }
    private val session = env.createSession(model, options)

    override fun listen(sound: FloatArray, beats: FloatArray, keys: FloatArray, into: ChordProbabilities) {
        val frames = DetailedChords.WINDOW_FRAMES.toLong()
        tensor(sound, 1, 2, DetailedChords.WINDOW_SAMPLES.toLong()).use { soundTensor ->
            tensor(beats, 1, frames, SongRhythm.BEAT_FEATURES.toLong()).use { beatsTensor ->
                tensor(keys, 1, frames, SongRhythm.KEY_FEATURES.toLong()).use { keysTensor ->
                    session.run(mapOf("sound" to soundTensor, "beats" to beatsTensor, "keys" to keysTensor)).use { result ->
                        fun read(name: String, to: FloatArray) {
                            (result.get(name).get() as OnnxTensor).floatBuffer.get(to)
                        }
                        read("detail", into.detail)
                        read("bass", into.bass)
                        read("boundary", into.boundary)
                    }
                }
            }
        }
    }

    private fun tensor(values: FloatArray, vararg shape: Long) = OnnxTensor.createTensor(env, FloatBuffer.wrap(values), shape)

    override fun close() {
        session.close()
        options.close()
    }

    private companion object {
        /** The fastest: with 2 a song takes half as long again, and 6 or 8 are no faster. Fewer on a phone with few cores. */
        const val THREADS = 4
    }
}
