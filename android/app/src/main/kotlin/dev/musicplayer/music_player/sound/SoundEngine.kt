package dev.musicplayer.music_player.sound

import android.content.Context
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import dev.musicplayer.music_player.bridge.SoundOutput
import dev.musicplayer.music_player.bridge.SoundState
import java.io.File
import java.io.IOException
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.Executors

/**
 * Ties the sound settings, the output detector and the playback service's sound processor
 * together, once per process (like [dev.musicplayer.music_player.playback.KnownSongs]). The
 * detector starts on first use and runs for the life of the process, so the right output's
 * settings play even while Flutter is not running.
 */
class SoundEngine private constructor(
    private val store: SoundSettingsStore,
    audioManager: AudioManager,
) {
    @Volatile
    private var activeOutputId: String = OutputRules.PHONE_ID

    private val processors = CopyOnWriteArrayList<SoundAudioProcessor>()
    private val stateListeners = CopyOnWriteArrayList<(SoundState) -> Unit>()

    /** Output changes save the file; this keeps that off the main thread. */
    private val worker = Executors.newSingleThreadExecutor()

    private val mainHandler = Handler(Looper.getMainLooper())
    private val detector = OutputDetector(audioManager, mainHandler) { output ->
        worker.execute { onOutputChanged(output) }
    }

    /**
     * A new sound processor for the playback service's player, playing the active output's
     * settings. [release] it when the player is released.
     */
    fun newProcessor(streamSongOf: SongLoudnessTracker): SoundAudioProcessor {
        val processor = SoundAudioProcessor(
            initialSpec = specOf(activeOutputId),
            streamSongOf = streamSongOf::songOf,
            log = { Log.i(TAG, it) },
        )
        processors.add(processor)
        return processor
    }

    fun release(processor: SoundAudioProcessor) {
        processors.remove(processor)
    }

    /** Called with the whole state when the output changes or a new device connects. */
    fun addStateListener(listener: (SoundState) -> Unit) {
        stateListeners.add(listener)
    }

    fun removeStateListener(listener: (SoundState) -> Unit) {
        stateListeners.remove(listener)
    }

    fun soundState(): SoundState = store.state(activeOutputId)

    /** Saves one output's settings and plays them at once if it is the active output. */
    fun setOutputSound(output: SoundOutput) {
        store.save(output)
        if (output.id == activeOutputId) pushSpec()
    }

    /** Throws IllegalArgumentException for the fixed outputs and the one playing now. */
    fun forgetOutput(outputId: String) {
        store.forget(outputId, activeOutputId)
    }

    /** The whole sound settings file's text, for a backup. */
    fun exportSettings(): String = store.exportJson()

    /**
     * Replaces every output's settings (a restore) and plays the active output's at once. Throws
     * IllegalArgumentException, changing nothing, for text that is not a sound settings file.
     */
    fun importSettings(text: String) {
        store.replaceAll(text)
        pushSpec()
        val state = soundState()
        stateListeners.forEach { it(state) }
    }

    private fun onOutputChanged(output: DetectedOutput) {
        activeOutputId = output.id
        try {
            store.onConnected(output)
        } catch (e: IOException) {
            // The output still switches; only its "last connected" time and new entry are unsaved.
            Log.e(TAG, "Sound settings not saved", e)
        }
        pushSpec()
        val state = soundState()
        stateListeners.forEach { it(state) }
    }

    private fun pushSpec() {
        val spec = specOf(activeOutputId)
        processors.forEach { it.setSpec(spec) }
    }

    private fun specOf(outputId: String): SoundChainSpec = SoundChainSpec.of(store.soundOf(outputId))

    companion object {
        private const val TAG = "SoundEngine"
        private const val SETTINGS_FILE_NAME = "sound_settings.json"

        @Volatile
        private var instance: SoundEngine? = null

        fun inThisProcess(context: Context): SoundEngine =
            instance ?: synchronized(this) {
                instance ?: create(context.applicationContext).also { instance = it }
            }

        private fun create(context: Context): SoundEngine {
            val store = SoundSettingsStore(File(context.filesDir, SETTINGS_FILE_NAME), System::currentTimeMillis)
            val engine = SoundEngine(store, context.getSystemService(AudioManager::class.java))
            // The detector lives on the main thread.
            if (Looper.myLooper() == Looper.getMainLooper()) {
                engine.detector.start()
            } else {
                engine.mainHandler.post(engine.detector::start)
            }
            return engine
        }
    }
}
