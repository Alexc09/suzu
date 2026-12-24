package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.bridge.ReverbRoom
import dev.musicplayer.music_player.sound.EffectTargets
import dev.musicplayer.music_player.sound.EngineSetting
import dev.musicplayer.music_player.sound.SongTempoStore
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.ln
import kotlin.math.roundToLong

/**
 * How long a saved song may ring on after its end: until it was quiet for [quietSeconds] on end, and [ringSeconds] at
 * most. Null [quietSeconds]: exactly [ringSeconds]. The fade out comes after it.
 */
data class SongFileTailLength(val ringSeconds: Double, val quietSeconds: Double?) {
    companion object {
        const val FADE_SECONDS = 0.2
        const val MOST_SECONDS = 10.0
        private const val MOST_RING_SECONDS = MOST_SECONDS - FADE_SECONDS

        /** Longer than the longest time between two echoes (1 s), or the song would stop between them. */
        private const val QUIET_WITH_DELAY_SECONDS = 1.1
        private const val QUIET_WITH_REVERB_SECONDS = 0.5

        // The delay's and the reverb's own standards and ranges (effect_settings.h, effect_stages.h). A damaged backup
        // can hold any number, also an endless one.
        private const val STANDARD_ECHO_BEATS = 0.75
        private const val STANDARD_FEEDBACK_PERCENT = 35.0
        private const val LEAST_FEEDBACK_PERCENT = 4.0
        private const val MOST_FEEDBACK_PERCENT = 90.0
        private const val LONGEST_ECHO_SECONDS = 1.0
        private val ECHO_BEATS = 0.125..2.0
        private val REVERB_SECONDS = 0.2..8.0

        /** -60 dB: a reverb's length is counted to there too. */
        private const val SILENT_SHARE = 0.001
        private const val SECONDS_PER_MINUTE = 60.0

        /** Null: nothing rings on, the file ends with the song. */
        fun of(sound: SongFileSound): SongFileTailLength? {
            val targets = sound.targets
            val hasDelay = targets.delay > 0
            val hasReverb = targets.reverb > 0
            if (!hasDelay && !hasReverb) return null
            // Lo-fi's hiss and crackle never get quiet, so there the length is worked out.
            if (targets.lofi > 0) {
                val seconds = (if (hasDelay) echoesSeconds(sound) else 0.0) + (if (hasReverb) reverbSeconds(targets) else 0.0)
                return SongFileTailLength(minOf(seconds, MOST_RING_SECONDS), quietSeconds = null)
            }
            return SongFileTailLength(MOST_RING_SECONDS, if (hasDelay) QUIET_WITH_DELAY_SECONDS else QUIET_WITH_REVERB_SECONDS)
        }

        private fun reverbSeconds(targets: EffectTargets): Double =
            targets.setting(EngineSetting.REVERB_DECAY)?.coerceIn(REVERB_SECONDS) ?: when (targets.room) {
                ReverbRoom.SMALL_ROOM -> 0.2
                ReverbRoom.STAGE -> 1.2
                ReverbRoom.HALL -> 3.1
            }

        private fun echoesSeconds(sound: SongFileSound): Double {
            val songBeatSeconds = sound.bpm?.takeIf { SongTempoStore.isMusical(it) }?.let { SECONDS_PER_MINUTE / it }
                ?: EffectTargets.FALLBACK_BEAT_SECONDS.toDouble()
            val echoBeats = sound.targets.setting(EngineSetting.DELAY_TIME)?.coerceIn(ECHO_BEATS) ?: STANDARD_ECHO_BEATS
            var echoSeconds = songBeatSeconds / sound.playback.speed * echoBeats
            while (echoSeconds > LONGEST_ECHO_SECONDS) echoSeconds /= 2
            val feedback = (sound.targets.setting(EngineSetting.DELAY_FEEDBACK) ?: STANDARD_FEEDBACK_PERCENT)
                .coerceIn(LEAST_FEEDBACK_PERCENT, MOST_FEEDBACK_PERCENT) / 100
            // The first echo is at full strength, each later one is weaker by the feedback.
            val echoes = 1 + ceil(ln(SILENT_SHARE) / ln(feedback))
            return echoes * echoSeconds
        }

        private fun EffectTargets.setting(setting: EngineSetting): Double? =
            settings.values[setting.ordinal].takeUnless { it.isNaN() }?.toDouble()
    }
}

/**
 * Ends a saved song: lets the first [songFramesLeft] frames through, then the sound that rings on for [length], then a
 * fade out. It counts the frames that come out and not those that go in, because the limiter gives them a little later.
 */
class SongFileTail(length: SongFileTailLength, private var songFramesLeft: Long, sampleRateHz: Int, private val channels: Int) {
    private val ringFrames = (length.ringSeconds * sampleRateHz).roundToLong()
    private val quietFrames = length.quietSeconds?.let { (it * sampleRateHz).roundToLong() } ?: Long.MAX_VALUE
    private val fadeFrames = (SongFileTailLength.FADE_SECONDS * sampleRateHz).roundToLong()
    private var rung = 0L
    private var quietOnEnd = 0L
    private var faded = 0L

    /** The file is complete: nothing more is wanted. */
    val isOver: Boolean get() = faded == fadeFrames

    /** Fades [samples] where needed, in place, and returns how many of its [frames] belong in the file. */
    fun take(samples: FloatArray, frames: Int): Int {
        for (frame in 0 until frames) {
            when {
                songFramesLeft > 0 -> songFramesLeft--
                isOver -> return frame
                rung < ringFrames && quietOnEnd < quietFrames -> {
                    rung++
                    quietOnEnd = if (isQuiet(samples, frame)) quietOnEnd + 1 else 0
                }
                else -> fade(samples, frame)
            }
        }
        return frames
    }

    private fun isQuiet(samples: FloatArray, frame: Int): Boolean {
        for (channel in 0 until channels) if (abs(samples[frame * channels + channel]) >= QUIET) return false
        return true
    }

    private fun fade(samples: FloatArray, frame: Int) {
        faded++
        val share = (fadeFrames - faded).toFloat() / fadeFrames
        for (channel in 0 until channels) samples[frame * channels + channel] *= share
    }

    private companion object {
        const val QUIET = 0.001f
    }
}
