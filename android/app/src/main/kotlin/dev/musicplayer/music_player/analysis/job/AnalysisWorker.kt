package dev.musicplayer.music_player.analysis.job

import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Process
import android.provider.MediaStore
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.EssentiaModels
import dev.musicplayer.music_player.analysis.ModelsMissingException
import dev.musicplayer.music_player.analysis.NonFiniteAnalysisException
import dev.musicplayer.music_player.analysis.SideBySideSettings
import dev.musicplayer.music_player.analysis.SongAnalyser
import dev.musicplayer.music_player.analysis.SongPart
import dev.musicplayer.music_player.analysis.SongTooShortException
import dev.musicplayer.music_player.analysis.TempoKeyDetectors
import dev.musicplayer.music_player.analysis.WhisperLanguageDetector
import dev.musicplayer.music_player.analysis.chords.ChordWork
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.sound.SongLoudnessStore
import kotlinx.coroutines.asCoroutineDispatcher
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.withContext
import java.util.concurrent.Executor
import java.util.concurrent.Executors

/**
 * Analyses the queued songs one at a time until the queue is empty, the user pauses, or
 * WorkManager stops it (charger unplugged, time limit); then WorkManager runs it again later and
 * it goes on with the next song. Songs are analysed on one low-priority thread, with BPM/key on a
 * second one alongside EffNet and Whisper, so playback and the screen keep their CPU.
 *
 * Priority: on battery both threads run at [Process.THREAD_PRIORITY_BACKGROUND] (10); while the
 * phone is plugged in one step above it (9), still below normal apps. The choice is made again
 * before each song. Which cores the job gets is decided by Android per process, not by this
 * priority: on a Galaxy S23 with the screen off the app's process is in the
 * "moderate" CPU set, the three small cores, and a fill-in takes 40-65 s; with the app open it
 * gets every core and takes 10-20 s. The second thread is what helps on the small cores.
 * Native threads take the priority of the thread that starts them: whisper.cpp
 * starts its threads for each song, ONNX Runtime once when EffNet loads.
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
        var isForeground: Boolean? = null
        val thread = Executors.newSingleThreadExecutor { work -> Thread(work, THREAD_NAME) }
        val tempoKeyThread = Executors.newSingleThreadExecutor { work -> Thread(work, TEMPO_KEY_THREAD_NAME) }
        // The priority is set again before each piece of work, as the charger comes and goes.
        val tempoKeyExecutor = Executor { work ->
            tempoKeyThread.execute {
                Process.setThreadPriority(priority)
                work.run()
            }
        }
        val dispatcher = thread.asCoroutineDispatcher()
        // Models load on first use, so a run of fill-ins never loads EffNet.
        var modelsLoadNs = 0L
        val models = lazy {
            val started = System.nanoTime()
            EssentiaModels(applicationContext.assets, JOB_INTRA_OP_THREADS).also { modelsLoadNs = System.nanoTime() - started }
        }
        val language = WhisperLanguageDetector.createIfBundled(applicationContext.assets, JOB_WHISPER_THREADS)
        try {
            val analyser = SongAnalyser(
                AudioDecoder(applicationContext, sideBySide = SideBySideSettings.fromAssets(applicationContext.assets)),
                models,
                language,
                TempoKeyDetectors.create(),
                tempoKeyExecutor,
            )
            while (!isStopped) {
                // The user waits for a song's chords, so they go first; a song already being analysed is finished.
                ChordWork.jobs(applicationContext).isBusy.first { !it }
                val state = repository.state.value
                val id = AnalysisJobPlan.next(state) ?: break
                val parts = AnalysisJobPlan.partsOf(state, id)
                // Before each song, so the notification names the song being analysed now.
                val promoted = notification.tryPromote(this, state) { repository.musicLeftMs(state) }
                if (promoted != isForeground) {
                    Log.i(TAG, if (promoted) "Runs as a foreground service" else "Runs without a foreground service: ${notification.lastRefusal}")
                    isForeground = promoted
                }
                priority = if (isPluggedIn()) PLUGGED_IN_PRIORITY else Process.THREAD_PRIORITY_BACKGROUND
                try {
                    withContext(dispatcher) {
                        Process.setThreadPriority(priority)
                        analyseOne(analyser, id, parts) { modelsLoadNs + language.loadNs }
                    }
                } catch (e: ModelsMissingException) {
                    Log.e(TAG, "Analysis models are missing", e)
                    return Result.failure()
                }
            }
        } finally {
            withContext(dispatcher) {
                language.close()
                if (models.isInitialized()) models.value.close()
            }
            dispatcher.close()
            tempoKeyThread.shutdown()
        }
        return Result.success()
    }

    /** [loadNs]: time spent loading models so far in this run. */
    private fun analyseOne(analyser: SongAnalyser, mediaStoreId: Long, parts: Set<SongPart>, loadNs: () -> Long) {
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)
        val isFillIn = SongPart.TAGS !in parts
        try {
            val screenBefore = AppOnScreen.inThisProcess.now()
            val loadNsBefore = loadNs()
            // nanoTime stands still while the phone is asleep, so a sleep is not counted as work.
            val started = System.nanoTime()
            val song = analyser.analyse(uri, parts)
            val workNs = System.nanoTime() - started - (loadNs() - loadNsBefore)
            // Only full analyses have tags: a fill-in says nothing about their speed.
            val measured = song.tags?.let {
                MeasuredSong.of(workNs / NANOS_PER_MS, it.audioDurationMs, screenBefore, AppOnScreen.inThisProcess.now())
            }
            // Playback levels songs from this store, also while Flutter is not running.
            if (song.extras.loudnessVersion > 0) loudnessStore.saveMeasured(mediaStoreId, song.extras.loudnessLufs)
            repository.saveResult(
                mediaStoreId,
                SongAnalysisCodec.encode(song),
                isFillIn,
                SongPart.toMask(song.failedParts.keys),
                measured,
            )
            if (song.failedParts.isNotEmpty()) {
                Log.w(TAG, "Song $mediaStoreId: ${song.failedParts.entries.joinToString { "${it.key} ${it.value}" }}; tried again after an app update")
            }
            val tags = song.tags?.timings
            Log.i(
                TAG,
                "Song $mediaStoreId ${if (isFillIn) "filled in" else "analysed"} in ${(System.nanoTime() - started) / NANOS_PER_MS} ms " +
                    "at priority $priority " +
                    "(decode ${song.decodeMs}, effnet ${tags?.effnetMs}, language ${song.extrasMs - song.tempoKeyMs}, " +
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
     * A failed full analysis, or every part of a failed fill-in, is not tried again until the app is
     * updated ([AnalysisJobPlan.forgetFailuresOfOtherBuilds]). A failed fill-in saves nothing, so
     * its song keeps its old values.
     */
    private fun markFailed(mediaStoreId: Long, error: Throwable) {
        Log.w(TAG, "Song $mediaStoreId could not be analysed: ${error.javaClass.simpleName} ${error.message}")
        repository.update { AnalysisJobPlan.finished(it, mediaStoreId, hasFailed = true) }
    }

    /** Thread priority for the current song; read by the BPM/key thread. */
    @Volatile private var priority = Process.THREAD_PRIORITY_BACKGROUND

    /** Plugged in to any charger (the battery may be full). */
    private fun isPluggedIn(): Boolean {
        val battery = applicationContext.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        return (battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) != 0
    }

    private companion object {
        const val TAG = "AnalysisWorker"
        const val THREAD_NAME = "song-analysis"
        const val TEMPO_KEY_THREAD_NAME = "song-tempo-key"

        /**
         * Priority 9: just above [Process.THREAD_PRIORITY_BACKGROUND] (10), the lowest that stays
         * out of the background CPU group; normal app threads run at 0.
         */
        const val PLUGGED_IN_PRIORITY = Process.THREAD_PRIORITY_BACKGROUND + Process.THREAD_PRIORITY_MORE_FAVORABLE
        const val NANOS_PER_MS = 1_000_000L

        /** ONNX Runtime threads per model run: 2 of the phone's 8 cores, to leave room for playback. */
        const val JOB_INTRA_OP_THREADS = 2

        /** whisper.cpp threads, for the same reason. */
        const val JOB_WHISPER_THREADS = 2
    }
}
