package dev.musicplayer.music_player.sound

import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.bridge.SoundEffects
import java.nio.ByteBuffer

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
) {
    val isAnyOn: Boolean
        get() = vocals > 0 || width != 0f || lofi > 0 || chorus > 0 || flanger > 0 || delay > 0 || reverb > 0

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

    /** Builds what [targets] need and frees what they don't. False: call again a little later. */
    fun prepare(sampleRateHz: Int, targets: EffectTargets): Boolean

    fun release()
}

/** [EffectsEngine] in C++ (src/main/cpp/effects). */
class NativeEffects : EffectsEngine {
    private val handle = create()

    override fun start(sampleRateHz: Int, isFresh: Boolean) = start(handle, sampleRateHz, isFresh)

    override fun setTargets(targets: EffectTargets) = with(targets) {
        setTargets(handle, vocals, width, lofi, chorus, flanger, delay, reverb, roomNumber(room), beatSeconds, level)
    }

    override fun process(sound: ByteBuffer, frames: Int, channels: Int): Boolean = process(handle, sound, frames, channels)

    override fun prepare(sampleRateHz: Int, targets: EffectTargets): Boolean =
        prepare(handle, sampleRateHz, targets.isAnyOn, if (targets.reverb > 0) roomNumber(targets.room) else NO_ROOM)

    override fun release() = destroy(handle)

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
        reverb: Float, room: Int, beatSeconds: Float, level: Float,
    )
    private external fun process(handle: Long, sound: ByteBuffer, frames: Int, channels: Int): Boolean
    private external fun prepare(handle: Long, sampleRateHz: Int, isAnyOn: Boolean, roomInUse: Int): Boolean

    private companion object {
        const val NO_ROOM = -1

        init {
            System.loadLibrary("effects")
        }
    }
}
