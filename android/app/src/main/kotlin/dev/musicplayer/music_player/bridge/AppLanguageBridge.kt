package dev.musicplayer.music_player.bridge

import android.content.Context
import dev.musicplayer.music_player.language.AppLanguage
import dev.musicplayer.music_player.widget.PlayerWidgetUpdater

/** Settings › App language, for the texts Kotlin shows ([AppLanguage]). */
class AppLanguageBridge(private val context: Context) : AppLanguageHostApi {
    override fun setAppLanguage(languageTag: String?) {
        // Nothing else may have started it yet, and the placed widgets change language too.
        PlayerWidgetUpdater.inThisProcess(context)
        AppLanguage.inThisProcess(context).pick(languageTag)
    }
}
