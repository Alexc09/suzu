package dev.musicplayer.music_player.analysis.job

import android.content.Context
import android.net.Uri
import android.os.Process
import dev.musicplayer.music_player.analysis.AnalysedSong
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.EssentiaModels
import dev.musicplayer.music_player.analysis.ModelThreads
import dev.musicplayer.music_player.analysis.SideBySideSettings
import dev.musicplayer.music_player.analysis.SongAnalyser
import dev.musicplayer.music_player.analysis.SongPart
import dev.musicplayer.music_player.analysis.TempoKeyDetectors
import dev.musicplayer.music_player.analysis.WhisperLanguageDetector
import java.util.concurrent.Executor
import java.util.concurrent.Executors

/** Analyses songs for [AnalysisWorker] and holds the models meanwhile. Used on one thread; tests pass their own. */
interface SongEngine {
    /** Time spent loading models so far. */
    val loadNs: Long

    fun analyse(uri: Uri, parts: Set<SongPart>): AnalysedSong

    /** Frees the models. */
    fun close()
}

/** Makes the [SongEngine] of one run; it asks for the thread priority again before each piece of work. */
fun interface SongEngineFactory {
    fun create(context: Context, priority: () -> Int): SongEngine
}

/** The real [SongEngine]. BPM/key runs on a second thread of its own. */
class ModelSongEngine(context: Context, priority: () -> Int) : SongEngine {
    private val tempoKeyThread = Executors.newSingleThreadExecutor { work -> Thread(work, TEMPO_KEY_THREAD_NAME) }

    // The priority is set again before each piece of work, as the charger comes and goes.
    private val tempoKeyExecutor = Executor { work ->
        tempoKeyThread.execute {
            Process.setThreadPriority(priority())
            work.run()
        }
    }
    private var modelsLoadNs = 0L

    // Models load on first use, so a run of fill-ins never loads EffNet.
    private val models = lazy {
        val started = System.nanoTime()
        EssentiaModels(context.assets, JOB_INTRA_OP_THREADS).also { modelsLoadNs = System.nanoTime() - started }
    }
    private val language = WhisperLanguageDetector.createIfBundled(context.assets, ModelThreads.of(JOB_WHISPER_THREADS))
    private val analyser = SongAnalyser(
        AudioDecoder(context, sideBySide = SideBySideSettings.fromAssets(context.assets)),
        models,
        language,
        TempoKeyDetectors.create(),
        tempoKeyExecutor,
    )

    override val loadNs: Long get() = modelsLoadNs + language.loadNs

    override fun analyse(uri: Uri, parts: Set<SongPart>): AnalysedSong = analyser.analyse(uri, parts)

    override fun close() {
        language.close()
        if (models.isInitialized()) models.value.close()
        tempoKeyThread.shutdown()
    }

    private companion object {
        const val TEMPO_KEY_THREAD_NAME = "song-tempo-key"

        /** ONNX Runtime threads per model run, to leave room for playback; fewer on a phone with few cores. */
        const val JOB_INTRA_OP_THREADS = 2

        /** whisper.cpp threads, for the same reason. */
        const val JOB_WHISPER_THREADS = 2
    }
}
