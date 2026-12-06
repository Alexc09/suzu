package dev.musicplayer.music_player.playback

import android.content.Context
import android.content.SharedPreferences
import java.util.concurrent.CopyOnWriteArrayList

/**
 * Settings › Playback, as the player uses them. Flutter saves the user's choices (they are
 * backed up there) and sends them after each change and at start; this is Kotlin's copy, kept
 * because the playback service also runs while Flutter is not running. The defaults are the
 * design's (tonal-settings.js DEFAULTS.play) and are used until Flutter first sends its values.
 */
data class PlaybackChoices(
    val isGapless: Boolean = true,
    /** The whole change from one song to the next, in ms; 0 = no fade. */
    val songFadeMs: Long = 0,
    /** How long the volume eases out before a pause and in after play, in ms; 0 = hard stop. */
    val pauseFadeMs: Long = DEFAULT_PAUSE_FADE_MS,
    val isResumeAfterCallOn: Boolean = true,
    val isPlayOnHeadphonesOn: Boolean = false,
    val isSkipSilenceOn: Boolean = false,
) {
    companion object {
        /** Flutter sends its own value; this one is used only before the first send. */
        const val DEFAULT_PAUSE_FADE_MS = 300L
    }
}

/** Kotlin's saved copy of [PlaybackChoices], with listeners told of each change. Thread safe. */
class PlaybackChoicesStore(private val preferences: SharedPreferences) {
    private val listeners = CopyOnWriteArrayList<(PlaybackChoices) -> Unit>()

    @Volatile
    private var current: PlaybackChoices = read()

    fun choices(): PlaybackChoices = current

    fun save(choices: PlaybackChoices) {
        preferences.edit()
            .putBoolean(KEY_GAPLESS, choices.isGapless)
            .putLong(KEY_SONG_FADE, choices.songFadeMs)
            .putLong(KEY_PAUSE_FADE, choices.pauseFadeMs)
            .putBoolean(KEY_RESUME_AFTER_CALL, choices.isResumeAfterCallOn)
            .putBoolean(KEY_PLAY_ON_HEADPHONES, choices.isPlayOnHeadphonesOn)
            .putBoolean(KEY_SKIP_SILENCE, choices.isSkipSilenceOn)
            .apply()
        if (choices == current) return
        current = choices
        listeners.forEach { it(choices) }
    }

    fun addListener(listener: (PlaybackChoices) -> Unit) {
        listeners += listener
    }

    fun removeListener(listener: (PlaybackChoices) -> Unit) {
        listeners -= listener
    }

    private fun read(): PlaybackChoices {
        val defaults = PlaybackChoices()
        return PlaybackChoices(
            isGapless = preferences.getBoolean(KEY_GAPLESS, defaults.isGapless),
            songFadeMs = preferences.getLong(KEY_SONG_FADE, defaults.songFadeMs).coerceAtLeast(0),
            pauseFadeMs = preferences.getLong(KEY_PAUSE_FADE, defaults.pauseFadeMs).coerceAtLeast(0),
            isResumeAfterCallOn = preferences.getBoolean(KEY_RESUME_AFTER_CALL, defaults.isResumeAfterCallOn),
            isPlayOnHeadphonesOn = preferences.getBoolean(KEY_PLAY_ON_HEADPHONES, defaults.isPlayOnHeadphonesOn),
            isSkipSilenceOn = preferences.getBoolean(KEY_SKIP_SILENCE, defaults.isSkipSilenceOn),
        )
    }

    companion object {
        private const val PREFERENCES_NAME = "playback_settings"
        private const val KEY_GAPLESS = "gapless"
        private const val KEY_SONG_FADE = "song_fade_ms"
        private const val KEY_PAUSE_FADE = "pause_fade_ms"
        private const val KEY_RESUME_AFTER_CALL = "resume_after_call"
        private const val KEY_PLAY_ON_HEADPHONES = "play_on_headphones"
        private const val KEY_SKIP_SILENCE = "skip_silence"

        @Volatile
        private var instance: PlaybackChoicesStore? = null

        /** One store per process, shared by the Flutter bridge and the playback service. */
        fun inThisProcess(context: Context): PlaybackChoicesStore =
            instance ?: synchronized(this) {
                instance ?: PlaybackChoicesStore(
                    context.applicationContext.getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE),
                ).also { instance = it }
            }
    }
}
