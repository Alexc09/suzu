package dev.musicplayer.music_player.fullbackup

import android.content.Context
import org.json.JSONException
import org.json.JSONObject

/** The [SongRestoreState] on the disk. */
class SongRestoreStateNote(context: Context) : JobStateNote<SongRestoreState>(context, "song_restore_state") {
    override fun jsonOf(state: SongRestoreState): JSONObject = when (state) {
        is SongRestoreState.Running -> JSONObject().put(KIND, RUNNING)
            .put(ID, state.id)
            .put(SONGS_DONE, state.songsDone)
            .put(SONG_COUNT, state.songCount)
            .put(PERCENT, state.percent)
        is SongRestoreState.Ended -> jsonOf(state.ending).put(ADDED_SONGS, state.addedSongs)
    }

    private fun jsonOf(ending: SongRestoreEnding): JSONObject {
        val json = JSONObject()
        return when (ending) {
            SongRestoreEnding.SongsBack -> json.put(KIND, SONGS_BACK)
            is SongRestoreEnding.NoRoom -> json.put(KIND, NO_ROOM).put(NEEDED_BYTES, ending.neededBytes).put(FREE_BYTES, ending.freeBytes)
            SongRestoreEnding.ZipGone -> json.put(KIND, ZIP_GONE)
            SongRestoreEnding.Stopped -> json.put(KIND, STOPPED)
            SongRestoreEnding.CutOff -> json.put(KIND, CUT_OFF)
            is SongRestoreEnding.Failed -> json.put(KIND, FAILED).put(REASON, ending.reason)
        }
    }

    override fun stateOf(json: JSONObject): SongRestoreState {
        val ending = when (val kind = json.getString(KIND)) {
            RUNNING -> return SongRestoreState.Running(
                json.getString(ID), json.getInt(SONGS_DONE), json.getInt(SONG_COUNT), json.getInt(PERCENT),
            )
            SONGS_BACK -> SongRestoreEnding.SongsBack
            NO_ROOM -> SongRestoreEnding.NoRoom(json.getLong(NEEDED_BYTES), if (json.has(FREE_BYTES)) json.getLong(FREE_BYTES) else null)
            ZIP_GONE -> SongRestoreEnding.ZipGone
            STOPPED -> SongRestoreEnding.Stopped
            CUT_OFF -> SongRestoreEnding.CutOff
            FAILED -> SongRestoreEnding.Failed(json.getString(REASON))
            else -> throw JSONException("Unknown kind $kind")
        }
        return SongRestoreState.Ended(ending, if (json.has(ADDED_SONGS)) json.getInt(ADDED_SONGS) else null)
    }

    private companion object {
        const val KIND = "kind"
        const val RUNNING = "running"
        const val SONGS_BACK = "songsBack"
        const val NO_ROOM = "noRoom"
        const val ZIP_GONE = "zipGone"
        const val STOPPED = "stopped"
        const val CUT_OFF = "cutOff"
        const val FAILED = "failed"
        const val ID = "id"
        const val SONGS_DONE = "songsDone"
        const val SONG_COUNT = "songCount"
        const val PERCENT = "percent"
        const val ADDED_SONGS = "addedSongs"
        const val NEEDED_BYTES = "neededBytes"
        const val FREE_BYTES = "freeBytes"
        const val REASON = "reason"
    }
}
