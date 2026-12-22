package dev.musicplayer.music_player.bridge

import android.util.Log
import dev.musicplayer.music_player.analysis.job.AnalysisJobPlan
import dev.musicplayer.music_player.analysis.job.AnalysisJobState
import dev.musicplayer.music_player.sound.LevelledSongReader
import dev.musicplayer.music_player.sound.ReplayGainReader
import dev.musicplayer.music_player.sound.SongLoudnessStore
import dev.musicplayer.music_player.sound.SongTempoStore
import dev.musicplayer.music_player.sound.SoundEngine
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * Flutter's sound settings calls, answered by the process-wide [SoundEngine] (file work off the
 * main thread), and the engine's output changes sent back through [SoundEvents]. One call per
 * change in each direction.
 */
class SoundBridge(
    private val engine: SoundEngine,
    private val events: SoundEvents,
    private val loudnessStore: SongLoudnessStore,
    private val tempoStore: SongTempoStore,
    replayGainReader: ReplayGainReader,
    analysisState: StateFlow<AnalysisJobState>,
) : SoundHostApi {
    private val scope: CoroutineScope = MainScope()

    private val stateChanged: (SoundState) -> Unit = { state ->
        scope.launch {
            try {
                events.onSoundStateChanged(state)
            } catch (e: BridgeError) {
                // No Dart listener (the screen is closing or not set up yet). Flutter reads the
                // whole state with getSoundState when it opens the sound screen.
                Log.w(TAG, "Sound event not delivered: ${e.message}")
            }
        }
    }

    private val levelledSongs = LevelledSongReader(
        replayGainReader,
        loudnessStore,
        engine::activeOutput,
        engine::loudnessInPlayer,
        { mediaStoreId -> AnalysisJobPlan.hasLoudnessFailed(analysisState.value, mediaStoreId) },
    )

    private val songChanged: (mediaStoreId: Long?) -> Unit = { mediaStoreId ->
        scope.launch {
            try {
                events.onLevellingChanged(mediaStoreId)
            } catch (e: BridgeError) {
                // No Dart listener: Song info asks for the song when it opens.
                Log.w(TAG, "Levelling event not delivered: ${e.message}")
            }
        }
    }

    private val anySongChanged: () -> Unit = { songChanged(null) }

    init {
        engine.addStateListener(stateChanged)
        engine.addLevellingListener(anySongChanged)
        loudnessStore.addSaveListener(songChanged)
        scope.launch {
            var before = analysisState.value
            analysisState.collect { now ->
                AnalysisJobPlan.loudnessFailureChanges(before, now).forEach(songChanged)
                before = now
            }
        }
    }

    override suspend fun getSoundState(): SoundState = withContext(Dispatchers.IO) { engine.soundState() }

    override suspend fun setOutputSound(output: SoundOutput) = withContext(Dispatchers.IO) {
        engine.setOutputSound(output)
    }

    override suspend fun forgetOutput(outputId: String) = withContext(Dispatchers.IO) {
        engine.forgetOutput(outputId)
    }

    override suspend fun exportSoundSettings(): String = withContext(Dispatchers.IO) { engine.exportSettings() }

    override suspend fun importSoundSettings(settingsJson: String) = withContext(Dispatchers.IO) {
        try {
            engine.importSettings(settingsJson)
        } catch (e: IllegalArgumentException) {
            throw BridgeError(INVALID_SOUND_SETTINGS, e.message, null)
        }
    }

    override suspend fun saveMeasuredLoudness(lufsByMediaStoreId: Map<Long, Double?>) = withContext(Dispatchers.IO) {
        loudnessStore.saveAllMeasured(lufsByMediaStoreId)
    }

    override suspend fun replaceSongTempos(bpmByMediaStoreId: Map<Long, Double>) = withContext(Dispatchers.IO) {
        tempoStore.replaceAll(bpmByMediaStoreId)
    }

    override suspend fun getLevelledSong(songId: Long, mediaStoreId: Long): LevelledSong? =
        withContext(Dispatchers.IO) { levelledSongs.read(songId, mediaStoreId) }

    /** Stops sending events; the engine keeps running for the playback service. */
    fun release() {
        engine.removeStateListener(stateChanged)
        engine.removeLevellingListener(anySongChanged)
        loudnessStore.removeSaveListener(songChanged)
        scope.cancel()
    }

    private companion object {
        const val TAG = "SoundBridge"
        const val INVALID_SOUND_SETTINGS = "invalid-sound-settings"
    }
}
