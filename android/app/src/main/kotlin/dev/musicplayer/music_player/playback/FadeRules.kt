package dev.musicplayer.music_player.playback

/**
 * Settings › Playback › "Fade between songs" as a volume curve. Media3's ExoPlayer plays one song
 * at a time through one audio output, so the songs do not overlap (a true crossfade would need a
 * second player behind the session, outside the sound engine's equalizer and levelling). Instead
 * the end of a song fades out over the first half of [fadeMs] and the next song fades in over the
 * second half, so the whole change takes [fadeMs].
 */
object SongFadeRule {
    /**
     * The song's volume (0 to 1) at [positionMs] of a song [durationMs] long (null when not known
     * yet). The end fades out only when another song follows ([hasNextSong]); the start fades in
     * only when the song began by itself after the last one ([startedByAutoAdvance]), not after a
     * tap on Next or a seek.
     */
    fun volume(
        positionMs: Long,
        durationMs: Long?,
        fadeMs: Long,
        hasNextSong: Boolean,
        startedByAutoAdvance: Boolean,
    ): Float {
        if (fadeMs <= 0) return 1f
        val halfMs = fadeMs / 2f
        var volume = 1f
        if (hasNextSong && durationMs != null && durationMs > 0) {
            val remainingMs = (durationMs - positionMs).coerceAtLeast(0)
            if (remainingMs < halfMs) volume = minOf(volume, remainingMs / halfMs)
        }
        if (startedByAutoAdvance && positionMs < halfMs) {
            volume = minOf(volume, positionMs.coerceAtLeast(0) / halfMs)
        }
        return volume.coerceIn(0f, 1f)
    }

    /** True while [volume] would be below 1 soon: the player checks the position more often then. */
    fun isNearFade(positionMs: Long, durationMs: Long?, fadeMs: Long, startedByAutoAdvance: Boolean): Boolean {
        if (fadeMs <= 0) return false
        val nearEnd = durationMs != null && durationMs - positionMs <= fadeMs
        val nearStart = startedByAutoAdvance && positionMs <= fadeMs
        return nearEnd || nearStart
    }
}

/** Settings › Playback › "Fade on pause and play": a straight ramp from [fromVolume] over [durationMs]. */
object PauseFadeRule {
    fun volume(elapsedMs: Long, durationMs: Long, fromVolume: Float, toVolume: Float): Float {
        if (durationMs <= 0 || elapsedMs >= durationMs) return toVolume
        val progress = elapsedMs.coerceAtLeast(0) / durationMs.toFloat()
        return fromVolume + (toVolume - fromVolume) * progress
    }

    /** How long a ramp from [fromVolume] to [toVolume] takes, so a half-done fade turns back at the same speed. */
    fun durationFor(fromVolume: Float, toVolume: Float, fullDurationMs: Long): Long =
        (kotlin.math.abs(toVolume - fromVolume) * fullDurationMs).toLong()
}
