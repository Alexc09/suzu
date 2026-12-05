package dev.musicplayer.music_player.analysis.job

import android.content.Context

/** [AnalysisJobStorage] in a private SharedPreferences file. */
class PrefsAnalysisJobStorage(context: Context) : AnalysisJobStorage {
    private val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    override fun load(): AnalysisJobState = AnalysisJobState(
        pending = ids(prefs.getString(PENDING, null)),
        failed = ids(prefs.getString(FAILED, null)).toSet(),
        doneCount = prefs.getInt(DONE, 0),
        totalCount = prefs.getInt(TOTAL, 0),
        onlyWhileCharging = prefs.getBoolean(ONLY_WHILE_CHARGING, true),
        isPaused = prefs.getBoolean(PAUSED, false),
    )

    // commit(), not apply(): the worker may be killed right after a song, and a lost write would
    // analyse that song again.
    override fun save(state: AnalysisJobState) {
        prefs.edit()
            .putString(PENDING, state.pending.joinToString(SEPARATOR))
            .putString(FAILED, state.failed.joinToString(SEPARATOR))
            .putInt(DONE, state.doneCount)
            .putInt(TOTAL, state.totalCount)
            .putBoolean(ONLY_WHILE_CHARGING, state.onlyWhileCharging)
            .putBoolean(PAUSED, state.isPaused)
            .commit()
    }

    override var scheduledWithCharging: Boolean?
        get() = if (prefs.contains(SCHEDULED_CHARGING)) prefs.getBoolean(SCHEDULED_CHARGING, true) else null
        set(value) {
            val edit = prefs.edit()
            if (value == null) edit.remove(SCHEDULED_CHARGING) else edit.putBoolean(SCHEDULED_CHARGING, value)
            edit.commit()
        }

    private fun ids(text: String?): List<Long> =
        text.orEmpty().split(SEPARATOR).mapNotNull { it.toLongOrNull() }

    private companion object {
        const val FILE = "analysis_job"
        const val PENDING = "pending"
        const val FAILED = "failed"
        const val DONE = "doneCount"
        const val TOTAL = "totalCount"
        const val ONLY_WHILE_CHARGING = "onlyWhileCharging"
        const val PAUSED = "paused"
        const val SCHEDULED_CHARGING = "scheduledWithCharging"
        const val SEPARATOR = ","
    }
}
