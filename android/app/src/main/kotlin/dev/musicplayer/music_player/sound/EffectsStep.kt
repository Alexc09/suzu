package dev.musicplayer.music_player.sound

import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

/** What the effects must know about the playing song. */
data class SongForEffects(val beatSeconds: Float, val level: Float, val isMono: Boolean)

/**
 * The effects' place in [SoundAudioProcessor]: hands new settings to the audio thread, and lets
 * [worker] (one thread) build and free what they need, so the audio thread never allocates or waits
 * while music plays. The native part is loaded the first time an effect is switched on.
 */
class EffectsStep(
    private val worker: ScheduledExecutorService,
    initialTargets: EffectTargets = EffectTargets.OFF,
    private val newEngine: () -> EffectsEngine = ::NativeEffects,
) {
    @Volatile
    private var wanted = initialTargets

    @Volatile
    private var engine: EffectsEngine? = if (initialTargets.isAnyOn) newEngine() else null

    @Volatile
    private var sampleRateHz = 0

    // The audio thread's.
    private var startedEngine: EffectsEngine? = null
    private var appliedWish: EffectTargets? = null
    private var appliedSong: SongForEffects? = null
    private var channelCount = 0

    /** False: leave this step out, the sound stays as it is. Audio thread. */
    var isActive = false
        private set

    /** Sound on its way through the effects: interleaved floats, at most [FRAMES_PER_CALL] frames. */
    var sound: ByteBuffer = ByteBuffer.allocateDirect(0)
        private set

    /** Plays with [targets] from the next buffer on (its beat and level come from the song). Any thread. */
    fun setTargets(targets: EffectTargets) {
        wanted = targets
        worker.execute {
            if (engine == null && targets.isAnyOn) engine = newEngine()
            prepare()
            // Once more a moment later: the audio thread may just be giving back a part that is needed again.
            worker.schedule(::prepareUntilSettled, SETTLE_MS, TimeUnit.MILLISECONDS)
        }
    }

    /** 8D is wanted: a one-channel file must then play on two channels. Any thread. */
    val isStereoWanted: Boolean get() = wanted.eightD > 0f

    /** After the player was released. */
    fun release() {
        // A little later: the player waits for its playback thread, but not for ever.
        worker.schedule({
            engine?.release()
            engine = null
        }, RELEASE_DELAY_MS, TimeUnit.MILLISECONDS)
    }

    private fun prepare(): Boolean = engine?.prepare(sampleRateHz, wanted) ?: true

    private fun prepareUntilSettled() {
        if (!prepare()) worker.schedule(::prepareUntilSettled, SETTLE_MS, TimeUnit.MILLISECONDS)
    }

    /** Audio thread, before the first sound of a stream. [isFresh]: see [EffectsEngine.start]. */
    fun start(sampleRateHz: Int, channelCount: Int, isFresh: Boolean, song: SongForEffects) {
        // The engine takes no very low or high rate: after such a song it must be switched on again.
        if (sampleRateHz != this.sampleRateHz) appliedWish = null
        this.sampleRateHz = sampleRateHz
        if (channelCount != this.channelCount) {
            this.channelCount = channelCount
            sound = ByteBuffer.allocateDirect(FRAMES_PER_CALL * channelCount * Float.SIZE_BYTES).order(ByteOrder.nativeOrder())
        }
        if (!isPossible) {
            isActive = false
            // The next song with one or two channels switches them on again.
            appliedWish = null
        }
        val engine = engine ?: return
        startedEngine = engine
        // The settings first: a fresh start begins with them, without a fade.
        apply(song)
        // A song that skips the effects ends the echo of the one before it: later it would sound into a third song.
        engine.start(sampleRateHz, isFresh || !isPossible)
    }

    /** Audio thread, before each buffer: picks up new settings and a changed song. */
    fun apply(song: SongForEffects) {
        val engine = engine ?: return
        val wanted = wanted
        if (!isPossible || (wanted === appliedWish && song == appliedSong)) return
        if (engine !== startedEngine) {
            // Just made, in the middle of a song. Nothing is on in it yet, so this builds nothing.
            startedEngine = engine
            engine.start(sampleRateHz, isFresh = false)
        }
        appliedWish = wanted
        appliedSong = song
        // Width does nothing to a mono song, so its loudness correction must not either.
        val width = if (song.isMono) 0f else wanted.width
        val targets = wanted.copy(width = width, beatSeconds = song.beatSeconds, level = song.level)
        engine.setTargets(targets)
        isActive = isActive || targets.isAnyOn
    }

    /** Audio thread: runs the first [frames] frames of [sound] through the effects, in place. */
    fun process(frames: Int) {
        isActive = engine?.process(sound, frames, channelCount) ?: false
    }

    /** More than two channels play without effects. */
    private val isPossible: Boolean get() = channelCount in 1..MOST_CHANNELS

    companion object {
        const val FRAMES_PER_CALL = 1024
        private const val MOST_CHANNELS = 2

        /** Longer than the last fade (about 0.1 s), after which the audio thread gives parts back. */
        private const val SETTLE_MS = 250L
        private const val RELEASE_DELAY_MS = 2_000L
    }
}
