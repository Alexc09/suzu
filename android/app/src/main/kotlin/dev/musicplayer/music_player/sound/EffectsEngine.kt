package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import java.nio.ByteBuffer

/**
 * Each effect's own settings, in the units the screens show. The order is the C++ `Setting` enum's
 * (effect_settings.h); [key] is the name in the bridge and the settings file. New ones go at the end.
 */
enum class EngineSetting(val key: String) {
    REVERB_DECAY("reverbDecay"),
    REVERB_PRE_DELAY("reverbPreDelay"),
    REVERB_HIGH_CUT("reverbHighCut"),
    REVERB_SIZE("reverbSize"),
    DELAY_TIME("delayTime"),
    DELAY_FEEDBACK("delayFeedback"),
    DELAY_PING_PONG("delayPingPong"),
    DELAY_TONE("delayTone"),
    CHORUS_RATE("chorusRate"),
    CHORUS_DEPTH("chorusDepth"),
    FLANGER_RATE("flangerRate"),
    FLANGER_DEPTH("flangerDepth"),
    FLANGER_FEEDBACK("flangerFeedback"),
    LOFI_CUTOFF("lofiCutoff"),
    LOFI_WOW_FLUTTER("lofiWowFlutter"),
    LOFI_DRIVE("lofiDrive"),
    LOFI_CRACKLE("lofiCrackle"),
    LOFI_HISS("lofiHiss"),
    VOCALS_BAND("vocalsBand"),
    VOCALS_CUT("vocalsCut"),
    WIDTH_MONO_BASS("widthMonoBass"),
    COMPRESSOR_THRESHOLD("compressorThreshold"),
    COMPRESSOR_RATIO("compressorRatio"),
    COMPRESSOR_ATTACK("compressorAttack"),
    COMPRESSOR_RELEASE("compressorRelease"),
    COMPRESSOR_DETECTOR("compressorDetector"),
    EIGHT_D_RATE("eightDRate"),
    EIGHT_D_SYNC("eightDSync"),
    EIGHT_D_BEATS("eightDBeats"),
    EIGHT_D_DEPTH("eightDDepth"),
    FILTER_TYPE("filterType"),
    FILTER_CUTOFF("filterCutoff"),
    FILTER_RESONANCE("filterResonance"),
    PHASER_RATE("phaserRate"),
    PHASER_DEPTH("phaserDepth"),
    PHASER_FEEDBACK("phaserFeedback"),
    PHASER_STAGES("phaserStages"),
    PHASER_SPREAD("phaserSpread"),
    ;

    companion object {
        private val byKey = entries.associateBy { it.key }

        /** The settings the engine knows, with a number; the rest is dropped. Ranges are the engine's to keep. */
        fun known(settings: Map<String, Double>): Map<String, Double> =
            settings.filter { (key, value) -> key in byKey && value.isFinite() }

        fun of(key: String): EngineSetting? = byKey[key]
    }
}

/** One float per [EngineSetting], NaN = standard. Compared by content. */
class EngineSettings private constructor(val values: FloatArray) {
    override fun equals(other: Any?) = other is EngineSettings && values.contentEquals(other.values)

    override fun hashCode() = values.contentHashCode()

    override fun toString() = EngineSetting.entries.zip(values.asList()).filter { !it.second.isNaN() }.toString()

    companion object {
        val STANDARD = EngineSettings(FloatArray(EngineSetting.entries.size) { Float.NaN })

        fun of(settings: Map<String, Double>): EngineSettings {
            if (settings.isEmpty()) return STANDARD
            val values = FloatArray(EngineSetting.entries.size) { Float.NaN }
            EngineSetting.known(settings).forEach { (key, value) -> values[EngineSetting.of(key)!!.ordinal] = value.toFloat() }
            return EngineSettings(values)
        }
    }
}

/**
 * What the effects should do to the playing song. Shares run from 0 (off) to 1, [width] from −1
 * (mono) over 0 (original) to 1.
 */
data class EffectTargets(
    val vocals: Float = 0f,
    val width: Float = 0f,
    val lofi: Float = 0f,
    val chorus: Float = 0f,
    val flanger: Float = 0f,
    val delay: Float = 0f,
    val reverb: Float = 0f,
    val room: ReverbRoom = ReverbRoom.STAGE,
    /** One beat of the sound as it reaches the effects, so after a change of speed. */
    val beatSeconds: Float = FALLBACK_BEAT_SECONDS,
    /** The gain the sound already got (levelling and preamp): lo-fi's distortion depends on the level. */
    val level: Float = 1f,
    val settings: EngineSettings = EngineSettings.STANDARD,
    val compressor: Float = 0f,
    val eightD: Float = 0f,
    val filter: Float = 0f,
    val phaser: Float = 0f,
) {
    val isAnyOn: Boolean
        get() = vocals > 0 || width != 0f || lofi > 0 || chorus > 0 || flanger > 0 || delay > 0 || reverb > 0 ||
            compressor > 0 || eightD > 0 || filter > 0 || phaser > 0

    companion object {
        /** For a song whose tempo is not known: 120 BPM, a common one. */
        const val FALLBACK_BEAT_SECONDS = 0.5f
        private const val FULL_PERCENT = 100L

        val OFF = EffectTargets()

        private fun share(percent: Long, lowest: Long = 0): Float =
            percent.coerceIn(lowest, FULL_PERCENT).toFloat() / FULL_PERCENT

        fun of(effects: SoundEffects): EffectTargets {
            if (!effects.isOn) return OFF
            return EffectTargets(
                vocals = share(effects.lowerVocals),
                width = share(effects.stereoWidth, lowest = -FULL_PERCENT),
                lofi = share(effects.lofi),
                chorus = share(effects.chorus),
                flanger = share(effects.flanger),
                delay = share(effects.delay),
                reverb = share(effects.reverb),
                room = effects.room,
                // The Filter tile's amount is its cutoff (TileMeanings): the engine plays the filter alone.
                settings = EngineSettings.of(TileMeanings.engineSettings(effects.settings, effects.filter)),
                compressor = share(effects.compressor),
                eightD = share(effects.eightD),
                filter = if (effects.filter > 0) 1f else 0f,
                phaser = share(effects.phaser),
            )
        }
    }
}

/**
 * The effects themselves ([NativeEffects]; a seam for tests). [start], [setTargets] and [process]
 * belong to the audio thread, [prepare] and [release] to one worker thread.
 */
interface EffectsEngine {
    /**
     * Sound of this rate follows. [isFresh]: the sound before it is gone (a seek, another song
     * picked), so its echoes go too. May allocate; no sound passes meanwhile.
     */
    fun start(sampleRateHz: Int, isFresh: Boolean)

    fun setTargets(targets: EffectTargets)

    /**
     * Changes [frames] interleaved floats in the direct buffer [sound] in place. False when nothing
     * is on and the last fade is done: the sound is untouched and the next calls can be left out.
     */
    fun process(sound: ByteBuffer, frames: Int, channels: Int): Boolean

    /** Builds what [targets] need (the reverb for their room and settings) and frees what they don't. False: call again a little later. */
    fun prepare(sampleRateHz: Int, targets: EffectTargets): Boolean

    fun release()
}

/** [EffectsEngine] in C++ (src/main/cpp/effects). */
class NativeEffects : EffectsEngine {
    private val handle = create()

    /**
     * Held by the audio thread while it is in the engine, and by [release]: an audio thread that hung while the player
     * was let go must not go on in freed memory. [prepare] needs none: it is on [release]'s thread, and may take long.
     */
    private val inUse = Any()
    private var isReleased = false

    override fun start(sampleRateHz: Int, isFresh: Boolean) = whileKept { start(handle, sampleRateHz, isFresh) }

    override fun setTargets(targets: EffectTargets) = with(targets) {
        whileKept {
            setTargets(
                handle, vocals, width, lofi, chorus, flanger, delay, reverb, roomNumber(room), beatSeconds, level, settings.values,
                compressor, eightD, filter, phaser,
            )
        }
    }

    override fun process(sound: ByteBuffer, frames: Int, channels: Int): Boolean {
        var isChanged = false
        whileKept { isChanged = process(handle, sound, frames, channels) }
        return isChanged
    }

    private inline fun whileKept(use: () -> Unit) = synchronized(inUse) { if (!isReleased) use() }

    override fun prepare(sampleRateHz: Int, targets: EffectTargets): Boolean =
        prepare(handle, sampleRateHz, targets.isAnyOn, if (targets.reverb > 0) roomNumber(targets.room) else NO_ROOM, targets.settings.values)

    override fun release() = synchronized(inUse) {
        if (!isReleased) destroy(handle)
        isReleased = true
    }

    /** The room's place in kRooms (effect_stages.h). */
    private fun roomNumber(room: ReverbRoom) = when (room) {
        ReverbRoom.SMALL_ROOM -> 0
        ReverbRoom.STAGE -> 1
        ReverbRoom.HALL -> 2
    }

    private external fun create(): Long
    private external fun destroy(handle: Long)
    private external fun start(handle: Long, sampleRateHz: Int, isFresh: Boolean)
    private external fun setTargets(
        handle: Long, vocals: Float, width: Float, lofi: Float, chorus: Float, flanger: Float, delay: Float,
        reverb: Float, room: Int, beatSeconds: Float, level: Float, settings: FloatArray,
        compressor: Float, eightD: Float, filter: Float, phaser: Float,
    )
    private external fun process(handle: Long, sound: ByteBuffer, frames: Int, channels: Int): Boolean
    private external fun prepare(handle: Long, sampleRateHz: Int, isAnyOn: Boolean, roomInUse: Int, settings: FloatArray): Boolean

    private companion object {
        const val NO_ROOM = -1

        init {
            System.loadLibrary("effects")
        }
    }
}
