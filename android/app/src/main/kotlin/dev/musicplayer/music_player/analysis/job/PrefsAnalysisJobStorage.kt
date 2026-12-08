package dev.musicplayer.music_player.analysis.job

import android.content.Context
import android.content.SharedPreferences

/** [AnalysisJobStorage] in a private SharedPreferences file. */
class PrefsAnalysisJobStorage(context: Context) : AnalysisJobStorage {
    private val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    override fun load(): AnalysisJobState = AnalysisJobState(
        pending = ids(prefs.getString(PENDING, null)),
        fillIn = parseMasks(prefs.getString(FILL_IN, null)),
        failed = ids(prefs.getString(FAILED, null)).toSet(),
        failedParts = parseMasks(prefs.getString(FAILED_PARTS, null)),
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
            .putString(FILL_IN, masks(state.fillIn))
            .putString(FAILED, state.failed.joinToString(SEPARATOR))
            .putString(FAILED_PARTS, masks(state.failedParts))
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

    private fun masks(byId: Map<Long, Int>): String =
        byId.entries.joinToString(SEPARATOR) { "${it.key}$MASK_SEPARATOR${it.value}" }

    private fun ids(text: String?): List<Long> =
        text.orEmpty().split(SEPARATOR).mapNotNull { it.toLongOrNull() }

    /** "id:mask,id:mask" → map; malformed entries are skipped. */
    private fun parseMasks(text: String?): Map<Long, Int> =
        text.orEmpty().split(SEPARATOR).mapNotNull { entry ->
            val (id, mask) = entry.split(MASK_SEPARATOR).takeIf { it.size == 2 } ?: return@mapNotNull null
            val parsedId = id.toLongOrNull() ?: return@mapNotNull null
            val parsedMask = mask.toIntOrNull() ?: return@mapNotNull null
            parsedId to parsedMask
        }.toMap()

    private companion object {
        const val FILL_IN = "fillIn"
        const val MASK_SEPARATOR = ":"
        const val FILE = "analysis_job"
        const val PENDING = "pending"
        const val FAILED = "failed"
        const val FAILED_PARTS = "failedParts"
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
