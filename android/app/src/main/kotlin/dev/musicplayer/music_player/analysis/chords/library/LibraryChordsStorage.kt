package dev.musicplayer.music_player.analysis.chords.library

import android.content.Context
import android.content.SharedPreferences
import dev.musicplayer.music_player.analysis.chords.ChordModel
import dev.musicplayer.music_player.analysis.job.AnalysisSpeed
import dev.musicplayer.music_player.analysis.job.SongAtWork

/** The song at work. [isStopped]: Android has stopped the worker during it, so a later end of the app is not its fault. */
data class LibrarySongAtWork(val song: SongAtWork, val isStopped: Boolean = false)

/** Saves the run; the real one uses SharedPreferences, tests keep it in memory. */
interface LibraryChordsStorage {
    fun load(): LibraryChordsState
    fun save(state: LibraryChordsState)

    /** The charging rule the scheduled work was given; null when none is scheduled. */
    var scheduledWithCharging: Boolean?

    /** Still there after the app died on it. */
    var songAtWork: LibrarySongAtWork?
}

/**
 * [LibraryChordsStorage] in a private SharedPreferences file. commit(), not apply(): the process may be killed right
 * after.
 */
class PrefsLibraryChordsStorage(context: Context) : LibraryChordsStorage {
    private val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    override fun load() = LibraryChordsState(
        model = ChordModel.entries.firstOrNull { it.name == prefs.getString(MODEL, null) } ?: ChordModel.FAST,
        pending = pairs(PENDING).map { (id, durationMs) -> LibraryChordsSong(id, durationMs) },
        doneCount = prefs.getInt(DONE, 0),
        failed = ids(FAILED),
        givenUp = ids(GIVEN_UP),
        deathPoints = pairs(DEATH_POINTS).associate { (id, points) -> id to points.toInt() },
        build = prefs.getLong(BUILD, 0L),
        onlyWhileCharging = prefs.getBoolean(ONLY_WHILE_CHARGING, true),
        isAllowed = prefs.getBoolean(ALLOWED, true),
        speeds = ChordModel.entries.filter { prefs.contains(it.name + SONG_COUNT) }.associateWith {
            AnalysisSpeed(prefs.getLong(it.name + WORK_MS, 0L), prefs.getLong(it.name + MUSIC_MS, 0L), prefs.getInt(it.name + SONG_COUNT, 0))
        },
    )

    override fun save(state: LibraryChordsState) {
        val edit = prefs.edit()
            .putString(MODEL, state.model.name)
            .putString(PENDING, state.pending.joinToString(SEPARATOR) { "${it.mediaStoreId}$PAIR_SEPARATOR${it.durationMs}" })
            .putInt(DONE, state.doneCount)
            .putString(FAILED, state.failed.joinToString(SEPARATOR))
            .putString(GIVEN_UP, state.givenUp.joinToString(SEPARATOR))
            .putString(DEATH_POINTS, state.deathPoints.entries.joinToString(SEPARATOR) { "${it.key}$PAIR_SEPARATOR${it.value}" })
            .putLong(BUILD, state.build)
            .putBoolean(ONLY_WHILE_CHARGING, state.onlyWhileCharging)
            .putBoolean(ALLOWED, state.isAllowed)
        state.speeds.forEach { (model, speed) -> edit.putSpeed(model, speed) }
        edit.commit()
    }

    private fun SharedPreferences.Editor.putSpeed(model: ChordModel, speed: AnalysisSpeed) =
        putLong(model.name + WORK_MS, speed.workMs).putLong(model.name + MUSIC_MS, speed.musicMs).putInt(model.name + SONG_COUNT, speed.songCount)

    override var scheduledWithCharging: Boolean?
        get() = if (prefs.contains(SCHEDULED_CHARGING)) prefs.getBoolean(SCHEDULED_CHARGING, true) else null
        set(value) {
            val edit = prefs.edit()
            if (value == null) edit.remove(SCHEDULED_CHARGING) else edit.putBoolean(SCHEDULED_CHARGING, value)
            edit.commit()
        }

    override var songAtWork: LibrarySongAtWork?
        get() = if (!prefs.contains(AT_WORK_SONG)) null
        else LibrarySongAtWork(
            SongAtWork(prefs.getLong(AT_WORK_SONG, 0L), prefs.getInt(AT_WORK_PID, 0), prefs.getLong(AT_WORK_SINCE, 0L)),
            prefs.getBoolean(AT_WORK_STOPPED, false),
        )
        set(value) {
            val edit = prefs.edit()
            if (value == null) {
                edit.remove(AT_WORK_SONG).remove(AT_WORK_PID).remove(AT_WORK_SINCE).remove(AT_WORK_STOPPED)
            } else {
                edit.putLong(AT_WORK_SONG, value.song.songId).putInt(AT_WORK_PID, value.song.pid)
                    .putLong(AT_WORK_SINCE, value.song.startedAtMs).putBoolean(AT_WORK_STOPPED, value.isStopped)
            }
            edit.commit()
        }

    private fun ids(key: String): Set<Long> =
        prefs.getString(key, null).orEmpty().split(SEPARATOR).mapNotNullTo(LinkedHashSet()) { it.toLongOrNull() }

    /** "id:number,id:number"; malformed entries are skipped. */
    private fun pairs(key: String): List<Pair<Long, Long>> =
        prefs.getString(key, null).orEmpty().split(SEPARATOR).mapNotNull { entry ->
            val numbers = entry.split(PAIR_SEPARATOR).mapNotNull { it.toLongOrNull() }
            if (numbers.size == 2) numbers[0] to numbers[1] else null
        }

    private companion object {
        const val FILE = "library_chords"
        const val MODEL = "model"
        const val PENDING = "pending"
        const val DONE = "doneCount"
        const val FAILED = "failed"
        const val GIVEN_UP = "givenUp"
        const val DEATH_POINTS = "deathPoints"
        const val BUILD = "build"
        const val ONLY_WHILE_CHARGING = "onlyWhileCharging"
        const val ALLOWED = "allowed"

        // A speed's keys: the model, then the value ("FASTWorkMs").
        const val WORK_MS = "WorkMs"
        const val MUSIC_MS = "MusicMs"
        const val SONG_COUNT = "SongCount"
        const val SCHEDULED_CHARGING = "scheduledWithCharging"
        const val AT_WORK_SONG = "atWorkSong"
        const val AT_WORK_PID = "atWorkPid"
        const val AT_WORK_SINCE = "atWorkSince"
        const val AT_WORK_STOPPED = "atWorkStopped"
        const val SEPARATOR = ","
        const val PAIR_SEPARATOR = ":"
    }
}
