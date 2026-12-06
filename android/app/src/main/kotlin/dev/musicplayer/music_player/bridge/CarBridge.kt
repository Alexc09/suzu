package dev.musicplayer.music_player.bridge

import dev.musicplayer.music_player.car.CarLibraryStore
import dev.musicplayer.music_player.playback.BluetoothAutoPlaySetting
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Flutter's car calls: the browse tree snapshot and the Bluetooth auto-play switch. */
class CarBridge(
    private val store: CarLibraryStore,
    private val autoPlaySetting: BluetoothAutoPlaySetting,
) : CarHostApi {
    override suspend fun setCarLibrary(snapshotJson: String) = withContext(Dispatchers.IO) {
        try {
            store.save(snapshotJson)
        } catch (e: IllegalArgumentException) {
            throw BridgeError("car-library-invalid", e.message)
        }
    }

    override suspend fun isBluetoothAutoPlayOn(): Boolean = withContext(Dispatchers.IO) { autoPlaySetting.isOn() }

    override suspend fun setBluetoothAutoPlay(isOn: Boolean) = withContext(Dispatchers.IO) { autoPlaySetting.set(isOn) }
}
