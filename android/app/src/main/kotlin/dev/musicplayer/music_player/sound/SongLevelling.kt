package dev.musicplayer.music_player.sound

/** Where a song's loudness came from. */
enum class LoudnessSource(val logName: String) {
    /** The file's ReplayGain track gain tag. */
    TAG("tag"),

    /** The phone's own measurement (analysis job, [SongLoudnessStore]). */
    MEASURED("measured"),

    /** Neither: a typical value. */
    ASSUMED("assumed"),
}

/** A song's loudness in LUFS and where that number came from. */
data class SongLoudness(val lufs: Double, val source: LoudnessSource)

/**
 * Loudness levelling: each song is turned up or down so it plays at the output's target loudness.
 */
object SongLevelling {
    /**
     * ReplayGain 2 tags say how far to move the song to reach −18 LUFS, so the song's own
     * loudness is −18 minus its track gain.
     */
    const val REPLAYGAIN_REFERENCE_LUFS = -18.0

    /**
     * A song with no tag and no measurement yet is taken to be at −14 LUFS: about where most
     * streaming-era masters sit, so an unknown song is changed little instead of being boosted
     * a lot (as an older, quieter master would need) or cut hard.
     */
    const val ASSUMED_LUFS_WHEN_UNKNOWN = -14.0

    /** Never cut a song by more than 20 dB, so a bad tag can't make it silent. */
    const val MIN_GAIN_DB = -20.0

    /** Never boost a song by more than 10 dB; the limiter catches the peaks of any boost. */
    const val MAX_GAIN_DB = 10.0

    /** Tag first, then the phone's measurement, then the assumed loudness. */
    fun loudnessOf(replayGainTrackGainDb: Double?, measuredLufs: Double?): SongLoudness = when {
        replayGainTrackGainDb != null ->
            SongLoudness(REPLAYGAIN_REFERENCE_LUFS - replayGainTrackGainDb, LoudnessSource.TAG)
        measuredLufs != null -> SongLoudness(measuredLufs, LoudnessSource.MEASURED)
        else -> SongLoudness(ASSUMED_LUFS_WHEN_UNKNOWN, LoudnessSource.ASSUMED)
    }

    /** The gain that brings [loudness] to [targetLufs]; 0 when levelling is off. */
    fun gainDb(isLevellingOn: Boolean, targetLufs: Double, loudness: SongLoudness): Double =
        if (isLevellingOn) (targetLufs - loudness.lufs).coerceIn(MIN_GAIN_DB, MAX_GAIN_DB) else 0.0

    /**
     * What the limits of [gainDb] leave out: above 0 the song stays that much softer than the
     * target, below 0 that much louder; 0 when it reaches the target or levelling is off.
     */
    fun missingDb(isLevellingOn: Boolean, targetLufs: Double, loudness: SongLoudness): Double =
        if (isLevellingOn) targetLufs - loudness.lufs - gainDb(true, targetLufs, loudness) else 0.0
}
