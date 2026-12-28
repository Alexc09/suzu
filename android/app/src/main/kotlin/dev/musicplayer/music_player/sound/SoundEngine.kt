package dev.musicplayer.music_player.sound

import android.content.Context
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import dev.musicplayer.music_player.bridge.SoundEffects
import dev.musicplayer.music_player.bridge.SoundOutput
import dev.musicplayer.music_player.bridge.SoundState
import java.io.File
import java.io.IOException
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlinx.coroutines.suspendCancellableCoroutine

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
    private var playingOn: DetectedOutput = OutputRules.phoneOutput

    /** The output music plays on now ([OutputRules]). */
    val activeOutputId: String get() = playingOn.id

    private val processors = CopyOnWriteArrayList<SoundAudioProcessor>()
    private val stateListeners = CopyOnWriteArrayList<(SoundState) -> Unit>()

    private val monoListeners = CopyOnWriteArrayList<(Boolean) -> Unit>()
    private val levellingListeners = CopyOnWriteArrayList<() -> Unit>()
    private val lastLevelling = AtomicReference<Levelling?>(null)
    private val pushLock = Any()

    /** The levels of the sound the playback service's player sends to the output. */
    val levelTap = SoundLevelTap()

    /** Whether the playing song is mono (the last one's answer while nothing plays). */
    @Volatile
    var isSongMono = false
        private set

    /** Output changes save the file, and effects are built and freed; this keeps both off the main and audio threads. */
    private val worker = Executors.newSingleThreadScheduledExecutor()

    /** The newest effects; the file follows [EFFECTS_SAVE_DELAY_MS] later. */
    @Volatile
    private var effects: SoundEffects = store.effects()
    private var isEffectsSavePlanned = false // the worker's
    private val effectsSaveListeners = mutableListOf<(Exception?) -> Unit>() // the worker's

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
            effects = EffectsStep(worker, EffectTargets.of(effects)),
            onMonoChanged = { isMono -> worker.execute { onMonoChanged(isMono) } },
            onSongChanged = { worker.execute(::tellLevellingListeners) },
        )
        processors.add(processor)
        return processor
    }

    fun release(processor: SoundAudioProcessor) {
        processors.remove(processor)
        processor.release()
    }

    /** Called with the whole state when the output changes or a new device connects. */
    fun addStateListener(listener: (SoundState) -> Unit) {
        stateListeners.add(listener)
    }

    fun removeStateListener(listener: (SoundState) -> Unit) {
        stateListeners.remove(listener)
    }

    fun soundState(): SoundState = store.state(activeOutputId)

    /** The output music plays on now; null for a new device whose settings are not made yet. */
    fun activeOutput(): SoundOutput? = soundState().run { outputs.firstOrNull { it.id == activeOutputId } }

    /** The loudness the player levels this song by, when it is the song in the player. */
    fun loudnessInPlayer(songId: Long): SongLoudness? =
        processors.firstNotNullOfOrNull { processor -> processor.streamSong?.takeIf { it.songId == songId }?.loudness }

    /** Called when levelling may do something else to a song: other settings, or a song started. */
    fun addLevellingListener(listener: () -> Unit) {
        levellingListeners.add(listener)
    }

    fun removeLevellingListener(listener: () -> Unit) {
        levellingListeners.remove(listener)
    }

    private fun tellLevellingListeners() = levellingListeners.forEach { it() }

    /** Saves one output's settings and plays them at once if it is the active output, also when it throws IOException (a full phone). */
    fun setOutputSound(output: SoundOutput) {
        try {
            store.save(output)
        } finally {
            if (output.id == activeOutputId) pushSpec()
        }
    }

    fun soundEffects(): SoundEffects = effects

    /**
     * Plays with [effects] at once and saves them shortly after, so a drag (many calls per second)
     * writes the file only now and then. Never blocks; call it on one thread, so the last call wins.
     * Settings the engine does not know are dropped.
     */
    fun setSoundEffects(effects: SoundEffects) {
        this.effects = effects.copy(settings = EngineSetting.known(effects.settings))
        pushEffects()
        worker.execute(::planEffectsSave)
    }

    /**
     * Returns once the effects that play now are in the file, and throws when they could not be written.
     * Waits for the planned save, so a caller after each change adds no writes.
     */
    suspend fun awaitEffectsSaved() = suspendCancellableCoroutine { waiting ->
        worker.execute {
            effectsSaveListeners += { failure ->
                if (failure == null) waiting.resume(Unit) else waiting.resumeWithException(failure)
            }
            planEffectsSave()
        }
    }

    private fun planEffectsSave() {
        if (isEffectsSavePlanned) return
        isEffectsSavePlanned = true
        worker.schedule(::saveEffects, EFFECTS_SAVE_DELAY_MS, TimeUnit.MILLISECONDS)
    }

    private fun saveEffects() {
        isEffectsSavePlanned = false
        val failure = try {
            store.saveEffects(effects)
            null
        } catch (e: Exception) { // Any: whoever waits must get an answer.
            // They still play; only a restart would forget them.
            Log.e(TAG, "Effects not saved", e)
            e
        }
        val listeners = effectsSaveListeners.toList()
        effectsSaveListeners.clear()
        listeners.forEach { it(failure) }
    }

    private fun pushEffects() {
        val targets = EffectTargets.of(effects)
        processors.forEach { it.setEffects(targets) }
    }

    fun addMonoListener(listener: (Boolean) -> Unit) {
        monoListeners.add(listener)
    }

    fun removeMonoListener(listener: (Boolean) -> Unit) {
        monoListeners.remove(listener)
    }

    private fun onMonoChanged(isMono: Boolean) {
        if (isMono == isSongMono) return
        isSongMono = isMono
        monoListeners.forEach { it(isMono) }
    }

    /** Throws IllegalArgumentException for the fixed outputs and the one playing now. */
    fun forgetOutput(outputId: String) {
        store.forget(outputId, activeOutputId)
    }

    /** The whole sound settings file's text, for a backup. */
    fun exportSettings(): String {
        try {
            store.saveEffects(effects)
        } catch (e: IOException) {
            // The text comes from memory, which has them.
            Log.e(TAG, "Effects not saved", e)
        }
        return store.exportJson()
    }

    /**
     * Replaces every output's settings and the effects (a restore) and plays the active output's at once. Throws
     * IllegalArgumentException, changing nothing, for text that is not a sound settings file.
     */
    fun importSettings(text: String) {
        store.replaceAll(text, playingOn)
        effects = store.effects()
        pushSpec()
        pushEffects()
        val state = soundState()
        stateListeners.forEach { it(state) }
    }

    private fun onOutputChanged(output: DetectedOutput) {
        playingOn = output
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

    /** Comes from several threads: whoever is last reads what all of them have changed. */
    private fun pushSpec() {
        val spec: SoundChainSpec
        synchronized(pushLock) {
            spec = specOf(activeOutputId)
            processors.forEach { it.setSpec(spec) }
        }
        // Not for equalizer changes: a dragged point sends many a second.
        val levelling = Levelling(activeOutputId, spec.isLevellingOn, spec.targetLufs, spec.isSofteningOn)
        if (lastLevelling.getAndSet(levelling) != levelling) tellLevellingListeners()
    }

    private fun specOf(outputId: String): SoundChainSpec = SoundChainSpec.of(store.soundOf(outputId))

    private data class Levelling(val outputId: String, val isOn: Boolean, val targetLufs: Double, val isSofteningOn: Boolean)

    companion object {
        private const val TAG = "SoundEngine"
        private const val EFFECTS_SAVE_DELAY_MS = 300L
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
