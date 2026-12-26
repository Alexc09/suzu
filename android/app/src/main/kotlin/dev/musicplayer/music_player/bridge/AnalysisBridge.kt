package dev.musicplayer.music_player.bridge

import android.content.ContentUris
import android.content.Context
import android.provider.MediaStore
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.EssentiaModels
import dev.musicplayer.music_player.analysis.ModelsMissingException
import dev.musicplayer.music_player.analysis.NonFiniteAnalysisException
import dev.musicplayer.music_player.analysis.SongAnalyser
import dev.musicplayer.music_player.analysis.SongAnalysis
import dev.musicplayer.music_player.analysis.SongTooShortException
import dev.musicplayer.music_player.analysis.AnalysisPartVersions as PartVersions
import dev.musicplayer.music_player.analysis.SongExtras as AnalysedExtras
import dev.musicplayer.music_player.analysis.job.AnalysisJobPlan
import dev.musicplayer.music_player.analysis.job.WaitingResults
import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import dev.musicplayer.music_player.analysis.job.AnalysisJobScheduler
import dev.musicplayer.music_player.analysis.job.AnalysisTimeLeft
import dev.musicplayer.music_player.analysis.job.JobActivity
import dev.musicplayer.music_player.analysis.job.SongAnalysisCodec
import android.util.Log
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.flowOn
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
    private val events: AnalysisEvents,
) : AnalysisHostApi {
    private val job = AnalysisJobRepository.get(context)
    private val scheduler = AnalysisJobScheduler(context, job)
    private val main = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val oneAtATime = Mutex()

    init {
        // Sends the job's status to Flutter on every change, while this engine lives.
        main.launch {
            combine(job.state, job.waiting, scheduler.isRunning()) { state, waiting, isRunning ->
                jobStatus(state, waiting, isRunning)
            }.flowOn(Dispatchers.IO).distinctUntilChanged().collect { status ->
                runCatching { events.onJobStatusChanged(status) }
                    .onFailure { Log.w(TAG, "Flutter did not take the analysis status: ${it.message}") }
            }
        }
    }

    override suspend fun startJob(mediaStoreIds: List<Long>, onlyWhileCharging: Boolean) = startOnDisk {
        val waiting = job.waitingIds()
        job.update { AnalysisJobPlan.add(it, mediaStoreIds, waiting, onlyWhileCharging) }
    }

    override suspend fun startJobAgain(mediaStoreIds: List<Long>, onlyWhileCharging: Boolean) = startOnDisk {
        job.startAgain(mediaStoreIds, onlyWhileCharging)
    }

    override suspend fun startFillIn(
        lengthIds: List<Long>,
        languageIds: List<Long>,
        tempoKeyIds: List<Long>,
        loudnessIds: List<Long>,
        onlyWhileCharging: Boolean,
    ) = startOnDisk {
        val waiting = job.waitingIds()
        job.update { AnalysisJobPlan.addFillIn(it, languageIds, tempoKeyIds, loudnessIds, waiting, onlyWhileCharging, lengthIds) }
    }

    override suspend fun partVersions(): AnalysisPartVersions = onDisk {
        AnalysisPartVersions(
            language = PartVersions.language(context.assets).toLong(),
            tempoKey = PartVersions.tempoKey().toLong(),
            loudness = PartVersions.loudness().toLong(),
        )
    }

    override suspend fun setOnlyWhileCharging(onlyWhileCharging: Boolean) = onDisk {
        job.update { it.copy(onlyWhileCharging = onlyWhileCharging) }
        scheduler.apply()
        Unit
    }

    override suspend fun setLibrarySongCount(songCount: Long) = onDisk {
        job.update { it.copy(librarySongCount = songCount.toInt()) }
        Unit
    }

    override suspend fun pauseJob() = onDisk {
        job.update { it.copy(isPaused = true) }
        scheduler.apply()
        Unit
    }

    override suspend fun resumeJob() = onDisk {
        job.update { it.copy(isPaused = false) }
        scheduler.apply()
        Unit
    }

    override suspend fun cancelJob() = onDisk {
        job.update(AnalysisJobPlan::cancel)
        scheduler.apply()
        Unit
    }

    override suspend fun removeFromJob(mediaStoreIds: List<Long>) = onDisk {
        job.update { AnalysisJobPlan.remove(it, mediaStoreIds) }
        scheduler.apply()
        Unit
    }

    override suspend fun songFilesChanged(mediaStoreIds: List<Long>, isSoundSame: Boolean) = onDisk {
        job.songFilesChanged(mediaStoreIds, isSoundSame)
        scheduler.apply()
        Unit
    }

    override suspend fun getJobStatus(): AnalysisJobStatus {
        val isRunning = scheduler.isRunning().first()
        return onDisk { jobStatus(job.state.value, job.waiting.value, isRunning) }
    }

    /** Full analyses first, then fill-ins, up to [maxCount] in all. */
    override suspend fun takeResults(maxCount: Long): List<PhoneAnalysisResult> = onDisk {
        val unreadable = mutableListOf<Long>()
        val full = job.inbox.read(maxCount.toInt())
        val files = full + job.fillInInbox.read(maxCount.toInt() - full.size)
        val results = files.mapNotNull { (id, bytes) ->
            try {
                val song = SongAnalysisCodec.decode(bytes)
                PhoneAnalysisResult(id, song.tags?.let { toBridge(it, modelLoadMs = 0) }, toBridge(song.extras))
            } catch (e: IllegalArgumentException) {
                Log.w(TAG, "Dropping an unreadable result of song $id: ${e.message}")
                unreadable += id
                null
            }
        }
        // An unreadable file (an older format) is analysed again next time.
        if (unreadable.isNotEmpty()) job.confirmResults(unreadable)
        results
    }

    override suspend fun confirmResults(mediaStoreIds: List<Long>) = onDisk { job.confirmResults(mediaStoreIds) }

    /** Songs that can't be scheduled leave the queue again, or they would look as if they were at work for ever. */
    private suspend fun startOnDisk(queue: () -> Unit) = onDisk {
        val before = job.state.value
        queue()
        val queued = job.state.value
        scheduler.apply()?.let { error ->
            job.update { if (it == queued) before else it }
            throw error
        }
        Unit
    }

    private suspend fun <T> onDisk(work: () -> T): T = withContext(Dispatchers.IO) { work() }

    /** May read the song lengths for the time left: call it off the main thread. */
    private fun jobStatus(
        state: dev.musicplayer.music_player.analysis.job.AnalysisJobState,
        waiting: WaitingResults,
        isRunning: Boolean,
    ): AnalysisJobStatus {
        val activity = AnalysisJobPlan.activity(state, isRunning)
        return AnalysisJobStatus(
            activity = when (activity) {
                JobActivity.IDLE -> AnalysisJobActivity.IDLE
                JobActivity.RUNNING -> AnalysisJobActivity.RUNNING
                JobActivity.WAITING_FOR_CHARGING -> AnalysisJobActivity.WAITING_FOR_CHARGING
                JobActivity.PAUSED -> AnalysisJobActivity.PAUSED
            },
            doneCount = state.doneCount.toLong(),
            totalCount = state.totalCount.toLong(),
            waitingResultCount = waiting.totalCount.toLong(),
            failedIds = state.failed.toList(),
            fillInCount = AnalysisJobPlan.fillInCount(state).toLong(),
            waitingFillInCount = waiting.fillInCount.toLong(),
            minutesLeft = AnalysisTimeLeft.minutesInApp(state, activity) { job.musicLeftMs(state) }?.toLong(),
        )
    }

    private fun toBridge(extras: AnalysedExtras) = SongExtras(
        languageVersion = extras.languageVersion.toLong(),
        language = extras.language?.code,
        languageProbability = extras.language?.probability,
        tempoKeyVersion = extras.tempoKeyVersion.toLong(),
        bpm = extras.tempoKey?.bpm,
        bpmConfidence = extras.tempoKey?.bpmConfidence,
        musicalKey = extras.tempoKey?.key,
        keyStrength = extras.tempoKey?.keyStrength,
        loudnessVersion = extras.loudnessVersion.toLong(),
        loudnessLufs = extras.loudnessLufs,
    )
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
        main.cancel()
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
        return SongAnalyser(AudioDecoder(context), lazyOf(loaded)).also { analyser = it }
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
        } catch (e: NonFiniteAnalysisException) {
            throw BridgeError(DECODE_FAILED_CODE, e.message, null)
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
        private const val TAG = "AnalysisBridge"
        private const val NANOS_PER_MS = 1_000_000L

        // Error codes the Dart side turns into SongAnalysisException.
        const val MODELS_MISSING_CODE = "analysis-models-missing"
        const val DECODE_FAILED_CODE = "analysis-decode-failed"
        const val TOO_SHORT_CODE = "analysis-too-short"
    }
}
