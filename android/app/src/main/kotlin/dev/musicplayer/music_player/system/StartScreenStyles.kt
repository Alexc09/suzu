package dev.musicplayer.music_player.system

import android.content.res.Resources
import dev.musicplayer.music_player.R

/** The Android 13+ start screen style for each theme in Settings › Look › Theme. */
object StartScreenStyles {
    /**
     * The style for [appTheme], an `AppThemeChoice` name from Flutter. `system` gives
     * [Resources.ID_NULL]: the manifest's LaunchTheme, which follows the phone's light or dark look.
     */
    fun forAppTheme(appTheme: String): Int = when (appTheme) {
        "system" -> Resources.ID_NULL
        "light" -> R.style.StartScreen_Light
        "dark" -> R.style.StartScreen_Dark
        "amoledBlack" -> R.style.StartScreen_Black
        "candy" -> R.style.StartScreen_Candy
        "sky" -> R.style.StartScreen_Sky
        "cloud" -> R.style.StartScreen_Cloud
        "fox" -> R.style.StartScreen_Fox
        else -> throw IllegalArgumentException("Unknown app theme $appTheme")
    }
}
