package dev.musicplayer.music_player.bridge

import android.util.Log
import dev.musicplayer.music_player.sound.SoundEngine
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/** Flutter's effects calls, answered by the process-wide [SoundEngine], and news about the playing song. */
class EffectsBridge(private val engine: SoundEngine, private val events: EffectsEvents) : EffectsHostApi {
    private val scope: CoroutineScope = MainScope()

    private val monoChanged: (Boolean) -> Unit = { isMono ->
        scope.launch {
            try {
                events.onSongMonoChanged(isMono)
            } catch (e: BridgeError) {
                // No Dart listener (the screen is closing or not set up yet). Flutter asks with isSongMono when it starts.
                Log.w(TAG, "Mono event not delivered: ${e.message}")
            }
        }
    }

    init {
        engine.addMonoListener(monoChanged)
    }

    // Both only touch memory, so they stay on the main thread and in the order Flutter sent them.
    override fun getSoundEffects(): SoundEffects = engine.soundEffects()

    override fun setSoundEffects(effects: SoundEffects) = engine.setSoundEffects(effects)

    override suspend fun whenSoundEffectsSaved() = engine.awaitEffectsSaved()

    override fun isSongMono(): Boolean = engine.isSongMono

    /** Stops sending events; the engine keeps running for the playback service. */
    fun release() {
        engine.removeMonoListener(monoChanged)
        scope.cancel()
    }

    private companion object {
        const val TAG = "EffectsBridge"
    }
}
