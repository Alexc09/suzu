package dev.musicplayer.music_player.analysis.job

import android.content.Context
import android.content.SharedPreferences

/**
 * [AnalysisJobStorage] in two private SharedPreferences files. The note of the song at work has its own: Android writes
 * a whole file for each change, and the other one holds the queue of the whole library.
 */
class PrefsAnalysisJobStorage(context: Context) : AnalysisJobStorage {
    private val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
    private val atWorkPrefs = context.getSharedPreferences(AT_WORK_FILE, Context.MODE_PRIVATE)

    init {
        takeOverOldNote()
    }

    /**
     * Earlier versions kept the note in [FILE]. Written to the new file first, then removed: a process that ends in
     * between still finds it. One left behind like that never replaces a newer note.
     */
    private fun takeOverOldNote() {
        val old = noteIn(prefs) ?: return
        if (noteIn(atWorkPrefs) == null) atWorkPrefs.edit().putNote(old).commit()
        prefs.edit().removeNote().commit()
    }

    override fun load(): AnalysisJobState = AnalysisJobState(
        pending = ids(prefs.getString(PENDING, null)),
        fillIn = parseCounts(prefs.getString(FILL_IN, null)),
        failed = ids(prefs.getString(FAILED, null)).toSet(),
        failedParts = parseCounts(prefs.getString(FAILED_PARTS, null)),
        retryAtStart = ids(prefs.getString(RETRY_AT_START, null)).toSet(),
        deaths = parseCounts(prefs.getString(DEATHS, null)),
        failuresBuild = prefs.getLong(FAILURES_BUILD, 0L),
        doneCount = prefs.getInt(DONE, 0),
        totalCount = prefs.getInt(TOTAL, 0),
        fillInDoneCount = prefs.getInt(FILL_IN_DONE, 0),
        fillInTotalCount = prefs.getInt(FILL_IN_TOTAL, 0),
        librarySongCount = prefs.getInt(LIBRARY_SONGS, 0),
        onlyWhileCharging = prefs.getBoolean(ONLY_WHILE_CHARGING, true),
        isPaused = prefs.getBoolean(PAUSED, false),
        speeds = AnalysisSpeeds(appOpen = speed(APP_OPEN), background = speed(BACKGROUND)),
    )

    // commit(), not apply(): the worker may be killed right after a song, and a lost write would
    // analyse that song again.
    override fun save(state: AnalysisJobState) {
        prefs.edit()
            .putString(PENDING, state.pending.joinToString(SEPARATOR))
            .putString(FILL_IN, counts(state.fillIn))
            .putString(FAILED, state.failed.joinToString(SEPARATOR))
            .putString(FAILED_PARTS, counts(state.failedParts))
            .putString(RETRY_AT_START, state.retryAtStart.joinToString(SEPARATOR))
            .putString(DEATHS, counts(state.deaths))
            .putLong(FAILURES_BUILD, state.failuresBuild)
            .putInt(DONE, state.doneCount)
            .putInt(TOTAL, state.totalCount)
            .putInt(FILL_IN_DONE, state.fillInDoneCount)
            .putInt(FILL_IN_TOTAL, state.fillInTotalCount)
            .putInt(LIBRARY_SONGS, state.librarySongCount)
            .putBoolean(ONLY_WHILE_CHARGING, state.onlyWhileCharging)
            .putBoolean(PAUSED, state.isPaused)
            .putSpeed(APP_OPEN, state.speeds.appOpen)
            .putSpeed(BACKGROUND, state.speeds.background)
            .commit()
    }

    override var scheduledWithCharging: Boolean?
        get() = if (prefs.contains(SCHEDULED_CHARGING)) prefs.getBoolean(SCHEDULED_CHARGING, true) else null
        set(value) {
            val edit = prefs.edit()
            if (value == null) edit.remove(SCHEDULED_CHARGING) else edit.putBoolean(SCHEDULED_CHARGING, value)
            edit.commit()
        }

    // commit() here too: the process may die on the song right after.
    override var songAtWork: SongAtWork?
        get() = noteIn(atWorkPrefs)
        set(value) {
            val edit = atWorkPrefs.edit()
            if (value == null) edit.removeNote() else edit.putNote(value)
            edit.commit()
        }

    private fun noteIn(file: SharedPreferences): SongAtWork? =
        if (!file.contains(AT_WORK_SONG)) null
        else SongAtWork(file.getLong(AT_WORK_SONG, 0L), file.getInt(AT_WORK_PID, 0), file.getLong(AT_WORK_SINCE, 0L))

    private fun SharedPreferences.Editor.putNote(note: SongAtWork) =
        putLong(AT_WORK_SONG, note.songId).putInt(AT_WORK_PID, note.pid).putLong(AT_WORK_SINCE, note.startedAtMs)

    private fun SharedPreferences.Editor.removeNote() =
        remove(AT_WORK_SONG).remove(AT_WORK_PID).remove(AT_WORK_SINCE)

    /** Nothing learned yet in a state saved before the speeds existed. */
    private fun speed(situation: String) = AnalysisSpeed(
        workMs = prefs.getLong(situation + WORK_MS, 0L),
        musicMs = prefs.getLong(situation + MUSIC_MS, 0L),
        songCount = prefs.getInt(situation + SONG_COUNT, 0),
    )

    private fun SharedPreferences.Editor.putSpeed(situation: String, speed: AnalysisSpeed) =
        putLong(situation + WORK_MS, speed.workMs)
            .putLong(situation + MUSIC_MS, speed.musicMs)
            .putInt(situation + SONG_COUNT, speed.songCount)

    /** A number (a part mask or a count) for each song: "id:number,id:number". */
    private fun counts(byId: Map<Long, Int>): String =
        byId.entries.joinToString(SEPARATOR) { "${it.key}$NUMBER_SEPARATOR${it.value}" }

    private fun ids(text: String?): List<Long> =
        text.orEmpty().split(SEPARATOR).mapNotNull { it.toLongOrNull() }

    /** The map of [counts]; malformed entries are skipped. */
    private fun parseCounts(text: String?): Map<Long, Int> =
        text.orEmpty().split(SEPARATOR).mapNotNull { entry ->
            val (id, number) = entry.split(NUMBER_SEPARATOR).takeIf { it.size == 2 } ?: return@mapNotNull null
            val parsedId = id.toLongOrNull() ?: return@mapNotNull null
            val parsedNumber = number.toIntOrNull() ?: return@mapNotNull null
            parsedId to parsedNumber
        }.toMap()

    private companion object {
        const val FILL_IN = "fillIn"
        const val NUMBER_SEPARATOR = ":"
        const val FILE = "analysis_job"
        const val AT_WORK_FILE = "analysis_job_at_work"
        const val PENDING = "pending"
        const val FAILED = "failed"
        const val FAILED_PARTS = "failedParts"

        /** Named when only files that could not be opened were in it. */
        const val RETRY_AT_START = "unreadable"

        const val DEATHS = "deaths"
        const val AT_WORK_SONG = "atWorkSong"
        const val AT_WORK_PID = "atWorkPid"
        const val AT_WORK_SINCE = "atWorkSince"
        const val FAILURES_BUILD = "failuresBuild"
        const val DONE = "doneCount"
        const val TOTAL = "totalCount"
        const val FILL_IN_DONE = "fillInDoneCount"
        const val FILL_IN_TOTAL = "fillInTotalCount"
        const val LIBRARY_SONGS = "librarySongCount"
        const val ONLY_WHILE_CHARGING = "onlyWhileCharging"
        const val PAUSED = "paused"

        // A speed's keys: the situation, then the value ("appOpenWorkMs").
        const val APP_OPEN = "appOpen"
        const val BACKGROUND = "background"
        const val WORK_MS = "WorkMs"
        const val MUSIC_MS = "MusicMs"
        const val SONG_COUNT = "SongCount"
        const val SCHEDULED_CHARGING = "scheduledWithCharging"
        const val SEPARATOR = ","
    }
}
