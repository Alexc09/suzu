package dev.musicplayer.music_player.bridge.setup

import android.content.Context
import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import dev.musicplayer.music_player.bridge.BridgeConnections
import dev.musicplayer.music_player.bridge.CarBridge
import dev.musicplayer.music_player.bridge.CarHostApi
import dev.musicplayer.music_player.bridge.ClosingTurn
import dev.musicplayer.music_player.bridge.EffectsBridge
import dev.musicplayer.music_player.bridge.EffectsEvents
import dev.musicplayer.music_player.bridge.EffectsHostApi
import dev.musicplayer.music_player.bridge.PlaybackSettingsHostApi
import dev.musicplayer.music_player.bridge.PlayerBridge
import dev.musicplayer.music_player.bridge.PlayerEvents
import dev.musicplayer.music_player.bridge.PlayerHostApi
import dev.musicplayer.music_player.bridge.QueueEditHostApi
import dev.musicplayer.music_player.bridge.SleepTimerEvents
import dev.musicplayer.music_player.bridge.SleepTimerHostApi
import dev.musicplayer.music_player.bridge.SoundBridge
import dev.musicplayer.music_player.bridge.SoundEvents
import dev.musicplayer.music_player.bridge.SoundHostApi
import dev.musicplayer.music_player.bridge.SoundLevelsBridge
import dev.musicplayer.music_player.bridge.SoundLevelsEvents
import dev.musicplayer.music_player.bridge.SoundLevelsHostApi
import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.playback.BluetoothAutoPlaySetting
import dev.musicplayer.music_player.playback.PlaybackChoicesStore
import dev.musicplayer.music_player.playback.PlaybackSettingsBridge
import dev.musicplayer.music_player.sound.Media3ReplayGainReader
import dev.musicplayer.music_player.sound.SongLoudnessStore
import dev.musicplayer.music_player.sound.SongTempoStore
import dev.musicplayer.music_player.sound.SoundEngine
import io.flutter.plugin.common.BinaryMessenger

/** The player and what changes how it plays. */
class PlaybackBridges(
    private val context: Context,
    private val messenger: BinaryMessenger,
    private val connections: BridgeConnections,
) {
    fun connectPlayer() {
        val bridge = PlayerBridge(context, PlayerEvents(messenger), SleepTimerEvents(messenger))
        PlayerHostApi.setUp(messenger, bridge)
        connections.add(ClosingTurn.FIRST, releaseTurn = ClosingTurn.PLAYER_RELEASE, release = bridge::release) {
            PlayerHostApi.setUp(messenger, null)
        }
        QueueEditHostApi.setUp(messenger, bridge)
        connections.add(ClosingTurn.QUEUE_EDIT) { QueueEditHostApi.setUp(messenger, null) }
        SleepTimerHostApi.setUp(messenger, bridge)
        connections.add(ClosingTurn.FIRST) { SleepTimerHostApi.setUp(messenger, null) }
    }

    fun connectSoundAndCar() {
        // Sound engine (milestone 3).
        val sound = SoundBridge(
            SoundEngine.inThisProcess(context),
            SoundEvents(messenger),
            SongLoudnessStore.inThisProcess(context),
            SongTempoStore.of(context),
            Media3ReplayGainReader(context),
            AnalysisJobRepository.get(context).state,
        )
        SoundHostApi.setUp(messenger, sound)
        connections.add(ClosingTurn.FIRST, releaseTurn = ClosingTurn.SOUND_RELEASE, release = sound::release) {
            SoundHostApi.setUp(messenger, null)
        }
        val effects = EffectsBridge(SoundEngine.inThisProcess(context), EffectsEvents(messenger))
        EffectsHostApi.setUp(messenger, effects)
        connections.add(ClosingTurn.FIRST, releaseTurn = ClosingTurn.SOUND_RELEASE, release = effects::release) {
            EffectsHostApi.setUp(messenger, null)
        }
        val levels = SoundLevelsBridge(SoundEngine.inThisProcess(context).levelTap, SoundLevelsEvents(messenger))
        SoundLevelsHostApi.setUp(messenger, levels)
        connections.add(ClosingTurn.FIRST, releaseTurn = ClosingTurn.SOUND_RELEASE, release = levels::release) {
            SoundLevelsHostApi.setUp(messenger, null)
        }
        // Android Auto and Bluetooth auto-play (milestone 6).
        CarHostApi.setUp(
            messenger,
            CarBridge(CarLibraryStore.inThisProcess(context), BluetoothAutoPlaySetting(context)),
        )
        connections.add(ClosingTurn.FIRST) { CarHostApi.setUp(messenger, null) }
        // Settings › Playback: fades, gapless, skip silence, call and headphone choices.
        PlaybackSettingsHostApi.setUp(messenger, PlaybackSettingsBridge(PlaybackChoicesStore.inThisProcess(context)))
        connections.add(ClosingTurn.FIRST) { PlaybackSettingsHostApi.setUp(messenger, null) }
    }
}
