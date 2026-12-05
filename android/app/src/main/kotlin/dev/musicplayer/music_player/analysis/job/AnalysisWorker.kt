package dev.musicplayer.music_player.analysis.job

import android.content.ContentUris
import android.content.Context
import android.os.Process
import android.provider.MediaStore
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.EssentiaModels
import dev.musicplayer.music_player.analysis.ModelsMissingException
import dev.musicplayer.music_player.analysis.SongAnalyser
import dev.musicplayer.music_player.analysis.SongTooShortException
import dev.musicplayer.music_player.library.AudioPermission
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
        try {
            val models = try {
                withContext(dispatcher) { EssentiaModels(applicationContext.assets, JOB_INTRA_OP_THREADS) }
            } catch (e: ModelsMissingException) {
                Log.e(TAG, "Analysis models are missing", e)
                return Result.failure()
            }
            models.use {
                val analyser = SongAnalyser(AudioDecoder(applicationContext), it)
                while (!isStopped) {
                    val id = AnalysisJobPlan.next(repository.state.value) ?: break
                    withContext(dispatcher) { analyseOne(analyser, id) }
                    if (isForeground) notification.update(this, remaining())
                }
            }
        } finally {
            dispatcher.close()
        }
        return Result.success()
    }

    private fun analyseOne(analyser: SongAnalyser, mediaStoreId: Long) {
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)
        try {
            val started = System.nanoTime()
            val analysis = analyser.analyse(uri)
            repository.saveResult(mediaStoreId, SongAnalysisCodec.encode(analysis))
            Log.i(TAG, "Song $mediaStoreId analysed in ${(System.nanoTime() - started) / NANOS_PER_MS} ms (decode ${analysis.timings.decodeMs}, effnet ${analysis.timings.effnetMs})")
        } catch (e: AudioDecodeException) {
            markFailed(mediaStoreId, e)
        } catch (e: SongTooShortException) {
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

    private fun markFailed(mediaStoreId: Long, error: Throwable) {
        Log.w(TAG, "Song $mediaStoreId could not be analysed: ${error.javaClass.simpleName} ${error.message}")
        repository.update { AnalysisJobPlan.finished(it, mediaStoreId, hasFailed = true) }
    }

    private fun remaining(): Int = repository.state.value.pending.size

    private companion object {
        const val TAG = "AnalysisWorker"
        const val THREAD_NAME = "song-analysis"
        const val NANOS_PER_MS = 1_000_000L

        /** ONNX Runtime threads per model run: 2 of the phone's 8 cores, to leave room for playback. */
        const val JOB_INTRA_OP_THREADS = 2
    }
}
