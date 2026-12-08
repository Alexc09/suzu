package dev.musicplayer.music_player.analysis.job

import kotlin.math.roundToLong

/**
 * One finished full analysis, for learning how fast this phone is: [workMs] of work (without
 * loading the models) for [musicMs] of music, with the app on screen or not.
 */
data class MeasuredSong(val workMs: Long, val musicMs: Long, val isAppOpen: Boolean) {
    companion object {
        /**
         * Null when the song says nothing about the phone's speed: the app came on or left the
         * screen while it ran ([before] and [after] differ), or a time is missing.
         */
        fun of(workMs: Long, musicMs: Long, before: AppOnScreen.Moment, after: AppOnScreen.Moment): MeasuredSong? =
            if (before != after || workMs <= 0 || musicMs <= 0) null
            else MeasuredSong(workMs, musicMs, before.isOnScreen)
    }
}

/**
 * This phone's learned speed in one situation: work time per time of music. Both sums count newer
 * songs more ([AnalysisTimeLeft.OLDER_SONGS_WEIGHT]); [songCount] is every song measured so far.
 */
data class AnalysisSpeed(val workMs: Long = 0, val musicMs: Long = 0, val songCount: Int = 0) {
    val isKnown get() = songCount >= AnalysisTimeLeft.SONGS_NEEDED && musicMs > 0

    fun with(song: MeasuredSong) = AnalysisSpeed(
        workMs = (workMs * AnalysisTimeLeft.OLDER_SONGS_WEIGHT).roundToLong() + song.workMs,
        musicMs = (musicMs * AnalysisTimeLeft.OLDER_SONGS_WEIGHT).roundToLong() + song.musicMs,
        songCount = songCount + 1,
    )
}

/**
 * The speeds with the app on screen and in the background. They are kept apart because Android
 * gives the job only the phone's small cores in the background, which is several times slower.
 */
data class AnalysisSpeeds(
    val appOpen: AnalysisSpeed = AnalysisSpeed(),
    val background: AnalysisSpeed = AnalysisSpeed(),
) {
    fun with(song: MeasuredSong) =
        if (song.isAppOpen) copy(appOpen = appOpen.with(song)) else copy(background = background.with(song))
}

/**
 * How long the waiting full analyses still take, free of Android so it can be unit tested. The only
 * place that works it out and rounds it: Flutter gets the rounded minutes and only puts them into
 * words, as [AnalysisNotification] does.
 */
object AnalysisTimeLeft {
    /** Songs to measure in a situation before its speed is used. */
    const val SONGS_NEEDED = 3

    /**
     * How much the songs measured so far still count once a new one is added. At 0.97 a song counts
     * half after about 23 newer ones: steady between fast MP3 and slow M4A files, and still
     * following the phone when it gets warm or is plugged in.
     */
    const val OLDER_SONGS_WEIGHT = 0.97

    /**
     * Rounded minutes left in the app, with the speed the app has on screen. Null while that is not
     * known yet, and when no time is shown: paused, waiting for charging, done, or only fill-ins left.
     */
    fun minutesInApp(state: AnalysisJobState, activity: JobActivity, musicLeftMs: () -> Long?): Int? =
        if (activity != JobActivity.RUNNING || AnalysisJobPlan.fullCount(state) == 0) null
        else minutes(state.speeds.appOpen, musicLeftMs)

    /** Rounded minutes left in the notification, with the speed in the background; null while not known yet. */
    fun minutesInBackground(state: AnalysisJobState, musicLeftMs: () -> Long?): Int? =
        minutes(state.speeds.background, musicLeftMs)

    private fun minutes(speed: AnalysisSpeed, musicLeftMs: () -> Long?): Int? {
        if (!speed.isKnown) return null
        val musicMs = musicLeftMs() ?: return null
        return roundedMinutes((musicMs.toDouble() * speed.workMs / speed.musicMs).roundToLong())
    }

    /**
     * Design "Song analysis: time left": 0 is "less than a minute", under 10 minutes to the minute,
     * under 1 hour to 5 minutes, under 3 hours to 15 minutes, then whole hours.
     */
    fun roundedMinutes(timeLeftMs: Long): Int {
        if (timeLeftMs < MS_PER_MINUTE) return 0
        val stepMinutes = when {
            timeLeftMs < 10 * MS_PER_MINUTE -> 1
            timeLeftMs < MINUTES_PER_HOUR * MS_PER_MINUTE -> 5
            timeLeftMs < 3 * MINUTES_PER_HOUR * MS_PER_MINUTE -> 15
            else -> MINUTES_PER_HOUR
        }
        val stepMs = stepMinutes * MS_PER_MINUTE
        return ((timeLeftMs + stepMs / 2) / stepMs).toInt() * stepMinutes
    }

    const val MINUTES_PER_HOUR = 60
    private const val MS_PER_MINUTE = 60_000L
}
