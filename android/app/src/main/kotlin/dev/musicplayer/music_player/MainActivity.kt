package dev.musicplayer.music_player

import dev.musicplayer.music_player.bridge.LibraryBridge
import dev.musicplayer.music_player.bridge.LibraryHostApi
import dev.musicplayer.music_player.bridge.PlayerBridge
import dev.musicplayer.music_player.bridge.PlayerEvents
import dev.musicplayer.music_player.bridge.PlayerHostApi
import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.library.MediaStoreScanner
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** Wires the Pigeon bridge to the Kotlin library and playback code. */
class MainActivity : FlutterActivity() {
    private val audioPermission by lazy { AudioPermission(this) }
    private var playerBridge: PlayerBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        LibraryHostApi.setUp(
            messenger,
            LibraryBridge(
                audioPermission,
                MediaStoreScanner(applicationContext.contentResolver),
                ArtworkLoader(applicationContext),
            ),
        )
        val bridge = PlayerBridge(applicationContext, PlayerEvents(messenger))
        PlayerHostApi.setUp(messenger, bridge)
        playerBridge = bridge
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        LibraryHostApi.setUp(messenger, null)
        PlayerHostApi.setUp(messenger, null)
        // Releasing the controller does not stop playback: the service keeps the player.
        playerBridge?.release()
        playerBridge = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (!audioPermission.onRequestPermissionsResult(requestCode)) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }
}
