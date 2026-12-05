package dev.musicplayer.music_player.analysis.job

import android.content.ContentUris
import android.content.Context
import android.os.Process
import android.provider.MediaStore
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import dev.musicplayer.music_player.analysis.AnalysedSong
import dev.musicplayer.music_player.analysis.AnalysisPartVersions
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.SongExtras
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.EssentiaModels
import dev.musicplayer.music_player.analysis.ModelsMissingException
import dev.musicplayer.music_player.analysis.NonFiniteAnalysisException
import dev.musicplayer.music_player.analysis.SongAnalyser
import dev.musicplayer.music_player.analysis.SongPart
import dev.musicplayer.music_player.analysis.SongTooShortException
import dev.musicplayer.music_player.analysis.TempoKeyDetectors
import dev.musicplayer.music_player.analysis.WhisperLanguageDetector
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.sound.SongLoudnessStore
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.withContext
import java.util.concurrent.Executors

/**
 * Analyses the queued songs one at a time until the queue is empty, the user pauses, or
 * WorkManager stops it (charger unplugged, time limit); then WorkManager runs it again later and
 * it goes on with the next song. Songs are analysed on one low-priority thread, so playback and
 * the screen keep their CPU.
 */
class AnalysisWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    private val repository = AnalysisJobRepository.get(context)
    private val notification = AnalysisNotification(context)
    private val loudnessStore = SongLoudnessStore.inThisProcess(context)

    override suspend fun doWork(): Result {
        if (!AudioPermission.isGranted(applicationContext)) {
            Log.w(TAG, "No audio permission: songs stay queued until the app runs again")
            return Result.success()
        }
        val isForeground = notification.tryPromote(this, remaining())
        val thread = Executors.newSingleThreadExecutor { work ->
            Thread({
                Process.setThreadPriority(Process.THREAD_PRIORITY_BACKGROUND)
                work.run()
            }, THREAD_NAME)
        }
        val dispatcher = thread.asCoroutineDispatcher()
        // Models load on first use, so a run of fill-ins never loads EffNet.
        val models = lazy { EssentiaModels(applicationContext.assets, JOB_INTRA_OP_THREADS) }
        val language = WhisperLanguageDetector.createIfBundled(applicationContext.assets, JOB_WHISPER_THREADS)
        try {
            val analyser = SongAnalyser(AudioDecoder(applicationContext), models, language, TempoKeyDetectors.create())
            while (!isStopped) {
                val state = repository.state.value
                val id = AnalysisJobPlan.next(state) ?: break
                val parts = AnalysisJobPlan.partsOf(state, id)
                try {
                    withContext(dispatcher) { analyseOne(analyser, id, parts) }
                } catch (e: ModelsMissingException) {
                    Log.e(TAG, "Analysis models are missing", e)
                    return Result.failure()
                }
                if (isForeground) notification.update(this, remaining())
            }
        } finally {
            withContext(dispatcher) {
                language.close()
                if (models.isInitialized()) models.value.close()
            }
            dispatcher.close()
        }
        return Result.success()
    }

    private fun analyseOne(analyser: SongAnalyser, mediaStoreId: Long, parts: Set<SongPart>) {
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)
        val isFillIn = SongPart.TAGS !in parts
        try {
            val started = System.nanoTime()
            val song = analyser.analyse(uri, parts)
            // Playback levels songs from this store, also while Flutter is not running.
            if (song.extras.loudnessVersion > 0) loudnessStore.saveMeasured(mediaStoreId, song.extras.loudnessLufs)
            repository.saveResult(mediaStoreId, SongAnalysisCodec.encode(song), isFillIn)
            val tags = song.tags?.timings
            Log.i(
                TAG,
                "Song $mediaStoreId ${if (isFillIn) "filled in" else "analysed"} in ${(System.nanoTime() - started) / NANOS_PER_MS} ms " +
                    "(decode ${tags?.decodeMs}, effnet ${tags?.effnetMs}, language ${song.extrasMs - song.tempoKeyMs}, " +
                    "tempo/key ${song.tempoKeyMs}, loudness ${song.loudnessMs}; " +
                    "language ${song.extras.language?.code} ${song.extras.language?.probability}; " +
                    "bpm ${song.extras.tempoKey?.bpm} key ${song.extras.tempoKey?.key}; " +
                    "loudness ${song.extras.loudnessLufs} LUFS)",
            )
        } catch (e: ModelsMissingException) {
            throw e
        } catch (e: AudioDecodeException) {
            markFailed(mediaStoreId, e)
        } catch (e: SongTooShortException) {
            markFailed(mediaStoreId, e)
        } catch (e: NonFiniteAnalysisException) {
            // Never handed to Flutter: NaN tags can't be saved, and one would block its whole batch.
            markFailed(mediaStoreId, e)
        } catch (e: OutOfMemoryError) {
            // A very long song (an hour-long mix) does not fit in the app's memory at 16 kHz. Its
            // buffers are gone once this returns, so the job goes on with the next song.
            markFailed(mediaStoreId, e)
        } catch (e: RuntimeException) {
            // One broken file must not stop the whole library (codec or ONNX Runtime errors).
            markFailed(mediaStoreId, e)
        }
    }

    /**
     * A full analysis that fails is never retried. A fill-in that fails is saved with its parts
     * worked out and empty, so it is not retried either and its tags stay as they are.
     */
    private fun markFailed(mediaStoreId: Long, error: Throwable) {
        Log.w(TAG, "Song $mediaStoreId could not be analysed: ${error.javaClass.simpleName} ${error.message}")
        val state = repository.state.value
        if (mediaStoreId in state.fillIn) {
            val parts = AnalysisJobPlan.partsOf(state, mediaStoreId)
            val empty = AnalysedSong(null, emptyExtras(parts), extrasMs = 0)
            repository.saveResult(mediaStoreId, SongAnalysisCodec.encode(empty), isFillIn = true)
        } else {
            repository.update { AnalysisJobPlan.finished(it, mediaStoreId, hasFailed = true) }
        }
    }

    private fun emptyExtras(parts: Set<SongPart>) = SongExtras(
        languageVersion = if (SongPart.LANGUAGE in parts) AnalysisPartVersions.language(applicationContext.assets) else 0,
        tempoKeyVersion = if (SongPart.TEMPO_KEY in parts) AnalysisPartVersions.tempoKey() else 0,
        loudnessVersion = if (SongPart.LOUDNESS in parts) AnalysisPartVersions.loudness() else 0,
    )

    private fun remaining(): Int = repository.state.value.pending.size

    private companion object {
        const val TAG = "AnalysisWorker"
        const val THREAD_NAME = "song-analysis"
        const val NANOS_PER_MS = 1_000_000L

        /** ONNX Runtime threads per model run: 2 of the phone's 8 cores, to leave room for playback. */
        const val JOB_INTRA_OP_THREADS = 2

        /** whisper.cpp threads, for the same reason. */
        const val JOB_WHISPER_THREADS = 2
    }
}
