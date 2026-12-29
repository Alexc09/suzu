package dev.musicplayer.music_player.playback

import dev.musicplayer.music_player.bridge.PlaybackSettings
import dev.musicplayer.music_player.bridge.PlaybackSettingsHostApi

/** Flutter's Settings › Playback choices, saved in Kotlin's copy; the player follows at once. */
class PlaybackSettingsBridge(private val store: PlaybackChoicesStore) : PlaybackSettingsHostApi {
    override suspend fun setPlaybackSettings(settings: PlaybackSettings) {
        store.save(choicesOf(settings))
    }

    companion object {
        fun choicesOf(settings: PlaybackSettings) = PlaybackChoices(
            isGapless = settings.isGapless,
            songFadeMs = settings.songFadeMs.coerceAtLeast(0),
            pauseFadeMs = settings.pauseFadeMs.coerceAtLeast(0),
            isResumeAfterCallOn = settings.isResumeAfterCallOn,
            isPlayOnHeadphonesOn = settings.isPlayOnHeadphonesOn,
            isSkipSilenceOn = settings.isSkipSilenceOn,
            isKeepQueueOn = settings.isKeepQueueOn,
        )
    }
}
