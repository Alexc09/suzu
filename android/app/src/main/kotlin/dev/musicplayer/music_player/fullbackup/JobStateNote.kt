package dev.musicplayer.music_player.fullbackup

import android.content.Context
import android.util.Log
import org.json.JSONException
import org.json.JSONObject

/**
 * The [JobState] on the disk, in the preferences [file], until the user has seen how the job ended: Android may end the
 * app's process first. A state that reads as running was cut off by that. Blocking.
 */
abstract class JobStateNote<State : JobState>(context: Context, private val file: String) {
    // Made only when it is read or written, which is off the main thread.
    private val preferences by lazy { context.getSharedPreferences(file, Context.MODE_PRIVATE) }

    protected abstract fun jsonOf(state: State): JSONObject

    /** Throws [JSONException] for a state that this version does not know. */
    protected abstract fun stateOf(json: JSONObject): State

    /** Notes [state], or forgets the noted one. Waits for the disk. */
    fun write(state: State?) {
        val isOnDisk = preferences.edit().putString(STATE, state?.let(::jsonOf)?.toString()).commit()
        if (!isOnDisk) Log.w(TAG, "The state was not noted in $file")
    }

    fun read(): State? = try {
        preferences.getString(STATE, null)?.let { stateOf(JSONObject(it)) }
    } catch (e: JSONException) {
        // Also a kind of end from another version of the app.
        null
    }

    private companion object {
        const val TAG = "JobStateNote"
        const val STATE = "state"
    }
}
