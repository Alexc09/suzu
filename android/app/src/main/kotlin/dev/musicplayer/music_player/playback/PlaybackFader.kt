package dev.musicplayer.music_player.playback

import android.os.Handler
import kotlin.math.abs

/** The part of the player the fader drives; [PlayerFadeTarget] is the real one. */
interface FadeTarget {
    val isPlaying: Boolean
    val playWhenReady: Boolean
    val positionMs: Long

    /** Null while the song's length is not known. */
    val durationMs: Long?

    /** Another song (or the same one, on repeat one) follows when this one ends. */
    val hasNextSong: Boolean
    fun setVolume(volume: Float)
    fun play()
    fun pause()
}

/**
 * Settings › Playback › "Fade between songs" and "Fade on pause and play", through the player's
 * own volume (the sound engine's levelling and equalizer are untouched). The volume is the song
 * fade ([SongFadeRule]) times the pause fade ([PauseFadeRule]). Runs on the player's thread; the
 * position is checked every [SLOW_CHECK_MS] while playing with a song fade on, and every frame
 * while a fade is under way.
 */
class PlaybackFader(
    private val target: FadeTarget,
    private val handler: Handler,
    private val nowMs: () -> Long,
    private val choices: () -> PlaybackChoices,
) {
    /** [isForced]: the sleep timer's fade, which runs even when "Fade on pause and play" is off. */
    private data class Ramp(
        val from: Float,
        val to: Float,
        val startMs: Long,
        val durationMs: Long,
        val pausesAtEnd: Boolean,
        val isForced: Boolean = false,
    )

    private var pauseVolume = 1f
    private var ramp: Ramp? = null

    /** Play was pressed while paused: the volume rises once the sound really starts. */
    private var isWaitingToRampIn = false
    private var startedByAutoAdvance = false
    private var appliedVolume = Float.NaN
    private val tick = Runnable { onTick() }

    /** The short fade of a pause that the user asked for is under way. */
    private val isPauseFading: Boolean get() = ramp?.let { it.pausesAtEnd && !it.isForced } == true

    /** Play, easing the volume in when "Fade on pause and play" is on. */
    fun play() {
        val fadeMs = choices().pauseFadeMs
        val current = ramp
        when {
            fadeMs <= 0 -> {
                stopPauseFade()
                target.play()
            }
            current != null && current.pausesAtEnd -> {
                startRamp(to = 1f, pausesAtEnd = false) // Turns back.
                // Android paused the music meanwhile, such as when the headphones were pulled out.
                if (!target.playWhenReady) target.play()
            }
            target.playWhenReady -> target.play()
            else -> {
                pauseVolume = 0f
                applyVolume()
                isWaitingToRampIn = true
                target.play()
                if (target.isPlaying) onIsPlayingChanged(true)
            }
        }
    }

    /** Pause, easing the volume out first when "Fade on pause and play" is on and music plays. */
    fun pause() {
        val fadeMs = choices().pauseFadeMs
        if (fadeMs <= 0 || !target.isPlaying) {
            pauseAtOnce()
            return
        }
        // The sleep timer's long fade gives way to the short one.
        if (isPauseFading) return
        isWaitingToRampIn = false
        startRamp(to = 0f, pausesAtEnd = true)
    }

    /**
     * Sleep timer: eases the volume out over [fadeMs] whatever "Fade on pause and play" says,
     * then pauses. Nothing playing: pauses at once. While it runs, [play] turns it back and
     * [pause] pauses with its own short fade, or at once with that off.
     */
    fun fadeOutAndPause(fadeMs: Long) {
        if (isPauseFading) return
        if (fadeMs <= 0 || !target.isPlaying) {
            pauseAtOnce()
            return
        }
        isWaitingToRampIn = false
        startRamp(to = 0f, pausesAtEnd = true, fullDurationMs = fadeMs, isForced = true)
    }

    /** The sleep timer was turned off or set anew: its fade turns back. Another fade goes on. */
    fun stopSleepFade() {
        if (ramp?.isForced == true) startRamp(to = 1f, pausesAtEnd = false)
    }

    fun onIsPlayingChanged(isPlaying: Boolean) {
        if (isPlaying && isWaitingToRampIn) {
            isWaitingToRampIn = false
            startRamp(to = 1f, pausesAtEnd = false)
            return
        }
        applyVolume()
        schedule()
    }

    /** A new song started; [isAutoAdvance] when the last one ended by itself (or repeats). */
    fun onSongChanged(isAutoAdvance: Boolean) {
        startedByAutoAdvance = isAutoAdvance
        applyVolume()
        schedule()
    }

    /** The user went back in the song, maybe to its start: heard at once, with no fade in. */
    fun onJumpedBack() {
        startedByAutoAdvance = false
        refresh()
    }

    /** A seek or a change of the settings: the volume is worked out again at once. */
    fun refresh() {
        if (choices().pauseFadeMs <= 0 && ramp?.isForced != true && (ramp != null || isWaitingToRampIn)) {
            if (ramp?.pausesAtEnd == true) pauseAtOnce() else stopPauseFade()
        }
        applyVolume()
        schedule()
    }

    /** Stops checking and leaves the player at full volume. */
    fun release() {
        handler.removeCallbacks(tick)
        ramp = null
        isWaitingToRampIn = false
        pauseVolume = 1f
        target.setVolume(1f)
        appliedVolume = 1f
    }

    /** The pause comes first: a fade under way would otherwise sound at full volume for a moment. */
    private fun pauseAtOnce() {
        target.pause()
        stopPauseFade()
    }

    private fun stopPauseFade() {
        ramp = null
        isWaitingToRampIn = false
        pauseVolume = 1f
        applyVolume()
        schedule()
    }

    private fun startRamp(
        to: Float,
        pausesAtEnd: Boolean,
        fullDurationMs: Long = choices().pauseFadeMs,
        isForced: Boolean = false,
    ) {
        val durationMs = PauseFadeRule.durationFor(pauseVolume, to, fullDurationMs)
        ramp = Ramp(pauseVolume, to, nowMs(), durationMs, pausesAtEnd, isForced)
        onTick()
    }

    private fun onTick() {
        val current = ramp
        if (current != null) {
            val elapsedMs = nowMs() - current.startMs
            pauseVolume = PauseFadeRule.volume(elapsedMs, current.durationMs, current.from, current.to)
            if (elapsedMs >= current.durationMs) {
                ramp = null
                if (current.pausesAtEnd) {
                    target.pause()
                    // Paused: nothing sounds, so the volume can go back for the next play.
                    pauseVolume = 1f
                }
            }
        }
        applyVolume()
        schedule()
    }

    private fun applyVolume() {
        val songVolume = SongFadeRule.volume(
            target.positionMs,
            target.durationMs,
            choices().songFadeMs,
            target.hasNextSong,
            startedByAutoAdvance,
        )
        val volume = songVolume * pauseVolume
        if (appliedVolume.isNaN() || abs(volume - appliedVolume) > MIN_VOLUME_STEP) {
            target.setVolume(volume)
            appliedVolume = volume
        }
    }

    private fun schedule() {
        handler.removeCallbacks(tick)
        val fadeMs = choices().songFadeMs
        val delayMs = when {
            ramp != null -> FAST_CHECK_MS
            !target.isPlaying || fadeMs <= 0 -> return
            SongFadeRule.isNearFade(target.positionMs, target.durationMs, fadeMs, startedByAutoAdvance) -> FAST_CHECK_MS
            else -> SLOW_CHECK_MS
        }
        handler.postDelayed(tick, delayMs)
    }

    companion object {
        /** About one frame: smooth enough that no steps can be heard. */
        const val FAST_CHECK_MS = 16L
        const val SLOW_CHECK_MS = 500L
        private const val MIN_VOLUME_STEP = 0.001f
    }
}
