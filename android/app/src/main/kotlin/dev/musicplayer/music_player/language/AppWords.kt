package dev.musicplayer.music_player.language

/** The app's texts (res/values/strings.xml) in the language the app shows now. Read them when used, never keep them. */
interface AppWords {
    fun text(id: Int, vararg values: Any): String

    fun plural(id: Int, count: Int, vararg values: Any): String
}
