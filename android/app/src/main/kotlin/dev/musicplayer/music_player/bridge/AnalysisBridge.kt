package dev.musicplayer.music_player.bridge

import android.content.ContentUris
import android.content.Context
import android.provider.MediaStore
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.EssentiaModels
import dev.musicplayer.music_player.analysis.ModelsMissingException
import dev.musicplayer.music_player.analysis.SongAnalyser
import dev.musicplayer.music_player.analysis.SongAnalysis
import dev.musicplayer.music_player.analysis.SongTooShortException
import dev.musicplayer.music_player.library.AudioPermission
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Flutter's song analysis calls. Songs are analysed one at a time on a background thread; the
 * models load on the first call and stay loaded until [release].
 */
class AnalysisBridge(
    private val context: Context,
    private val permission: AudioPermission,
) : AnalysisHostApi {
    private val oneAtATime = Mutex()
    private val cleanup = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private var analyser: SongAnalyser? = null
    private var models: EssentiaModels? = null

    override suspend fun analyseSong(mediaStoreId: Long): SongAnalysisResult {
        if (!permission.isGranted()) {
            throw BridgeError(LibraryBridge.PERMISSION_DENIED_CODE, "The audio permission is not granted", null)
        }
        return oneAtATime.withLock {
            withContext(Dispatchers.Default) {
                val loadStart = System.nanoTime()
                val songAnalyser = asBridgeErrors { analyser ?: load() }
                val modelLoadMs = (System.nanoTime() - loadStart) / NANOS_PER_MS
                val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)
                toBridge(asBridgeErrors { songAnalyser.analyse(uri) }, modelLoadMs)
            }
        }
    }

    /** Frees the models (about 30 MB of native memory) once any running analysis has finished. */
    fun release() {
        cleanup.launch {
            oneAtATime.withLock {
                models?.close()
                models = null
                analyser = null
            }
        }
    }

    private fun load(): SongAnalyser {
        val loaded = EssentiaModels(context.assets)
        models = loaded
        return SongAnalyser(AudioDecoder(context), loaded).also { analyser = it }
    }

    private fun <T> asBridgeErrors(work: () -> T): T =
        try {
            work()
        } catch (e: ModelsMissingException) {
            throw BridgeError(MODELS_MISSING_CODE, e.message, null)
        } catch (e: AudioDecodeException) {
            throw BridgeError(DECODE_FAILED_CODE, e.message, null)
        } catch (e: SongTooShortException) {
            throw BridgeError(TOO_SHORT_CODE, e.message, null)
        }

    private fun toBridge(analysis: SongAnalysis, modelLoadMs: Long): SongAnalysisResult {
        val embedding = ByteBuffer.allocate(analysis.embedding.size * Float.SIZE_BYTES).order(ByteOrder.LITTLE_ENDIAN)
        analysis.embedding.forEach { embedding.putFloat(it) }
        return SongAnalysisResult(
            embeddingFloat32Le = embedding.array(),
            styles = analysis.styles.map { (label, score) -> AnalysedStyle(label, score) },
            hasVocals = analysis.hasVocals,
            voiceProbability = analysis.voiceProbability,
            danceability = analysis.danceability,
            moodHappy = analysis.moodHappy,
            moodSad = analysis.moodSad,
            moodRelaxed = analysis.moodRelaxed,
            moodAggressive = analysis.moodAggressive,
            party = analysis.party,
            acoustic = analysis.acoustic,
            electronic = analysis.electronic,
            instrumentScores = analysis.instrumentScores,
            timings = AnalysisTimings(
                sampleRate = analysis.sampleRate.toLong(),
                audioDurationMs = analysis.audioDurationMs,
                patchCount = analysis.patchCount.toLong(),
                modelLoadMs = modelLoadMs,
                decodeMs = analysis.timings.decodeMs,
                resampleMelMs = analysis.timings.resampleMelMs,
                effnetMs = analysis.timings.effnetMs,
                headsMs = analysis.timings.headsMs,
            ),
        )
    }

    companion object {
        private const val NANOS_PER_MS = 1_000_000L

        // Error codes the Dart side turns into SongAnalysisException.
        const val MODELS_MISSING_CODE = "analysis-models-missing"
        const val DECODE_FAILED_CODE = "analysis-decode-failed"
        const val TOO_SHORT_CODE = "analysis-too-short"
    }
}
