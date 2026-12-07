package dev.musicplayer.music_player.zip

import android.content.Context
import android.net.Uri
import androidx.core.content.edit

/** Remembers the zip being written, so a half file can be deleted after the app was closed. */
class UnfinishedZip(context: Context) {
    data class Entry(val file: Uri, val name: String)

    private val preferences = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    /** Waits for the disk (commit): the app can be closed at any moment after this. */
    fun remember(entry: Entry) = preferences.edit(commit = true) {
        putString(URI, entry.file.toString())
        putString(NAME, entry.name)
    }

    fun read(): Entry? {
        val uri = preferences.getString(URI, null) ?: return null
        return Entry(Uri.parse(uri), preferences.getString(NAME, null).orEmpty())
    }

    fun forget() = preferences.edit(commit = true) { clear() }

    private companion object {
        const val FILE = "unfinished_zip"
        const val URI = "uri"
        const val NAME = "name"
    }
}
