package dev.musicplayer.music_player

import android.content.Intent
import android.graphics.Rect
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import androidx.annotation.VisibleForTesting
import dev.musicplayer.music_player.analysis.job.AppOnScreen
import dev.musicplayer.music_player.bridge.BridgeConnections
import dev.musicplayer.music_player.bridge.setup.AnalysisBridges
import dev.musicplayer.music_player.bridge.setup.PlaybackBridges
import dev.musicplayer.music_player.bridge.setup.SongFileBridges
import dev.musicplayer.music_player.bridge.setup.SystemBridges
import dev.musicplayer.music_player.extras.OpenRequests
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.lyrics.LyricsFolderGrants
import dev.musicplayer.music_player.lyrics.LyricsFolderPicker
import dev.musicplayer.music_player.playback.SavedQueueRestoreLink
import dev.musicplayer.music_player.system.ExportFolderPicker
import dev.musicplayer.music_player.system.MediaKeys
import dev.musicplayer.music_player.tageditor.CoverPicker
import dev.musicplayer.music_player.tageditor.TagWriteAccess
import dev.musicplayer.music_player.trash.MediaStoreTrashStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger

/** The app's screen: its own events, permission questions and pickers. The bridges to Flutter are in `bridge/setup`. */
class MainActivity : FlutterActivity() {
    private val audioPermission by lazy { AudioPermission(this) }
    private val exportFolderPicker by lazy { ExportFolderPicker(this) }
    private val lyricsFolderGrants by lazy { LyricsFolderGrants(applicationContext) }
    private val lyricsFolderPicker by lazy { LyricsFolderPicker(this, lyricsFolderGrants) }
    private val tagWriteAccess by lazy { TagWriteAccess(this) }
    private val coverPicker by lazy { CoverPicker(this) }
    private val mediaKeys by lazy { MediaKeys(getSystemService(AudioManager::class.java)) }
    private val trashStore by lazy { MediaStoreTrashStore(this) }
    private val connections = BridgeConnections()
    private var isClosedByApp = false

    // Flutter reads these three from the start intent, which any app can send: a wrong value would end the app.
    override fun getCachedEngineId(): String? = null

    override fun getCachedEngineGroupId(): String? = null

    override fun getBackgroundMode(): BackgroundMode = BackgroundMode.opaque

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // A widget's cover or title tap starts the app with "open Now playing". Not again when the
        // screen is rebuilt (turned) or the system brings the app back.
        if (savedInstanceState == null) OpenRequests.inThisProcess.onIntent(intent)
    }

    override fun onStart() {
        super.onStart()
        SavedQueueRestoreLink.inThisProcess.isSwipedAway = false
        AppOnScreen.inThisProcess.onActivityStarted()
    }

    override fun onStop() {
        AppOnScreen.inThisProcess.onActivityStopped()
        super.onStop()
    }

    /** Back on a main page. A swipe in the list of recent apps does not come here. */
    override fun finish() {
        isClosedByApp = true
        super.finish()
    }

    override fun onDestroy() {
        // A service that only runs for this screen hears nothing of a swipe (`onTaskRemoved`), and ends with it.
        if (isFinishing && !isClosedByApp) SavedQueueRestoreLink.inThisProcess.isSwipedAway = true
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        OpenRequests.inThisProcess.onIntent(intent)
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean = mediaKeys.handOn(event) || super.dispatchKeyEvent(event)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        connectBridges(flutterEngine.dartExecutor.binaryMessenger)
    }

    @VisibleForTesting
    internal fun connectBridges(messenger: BinaryMessenger) {
        // The groups take turns because the bridges start in a fixed order.
        val system = SystemBridges(this, messenger, connections, exportFolderPicker)
        val analysis = AnalysisBridges(applicationContext, messenger, connections, audioPermission)
        val songFiles = SongFileBridges(this, messenger, connections, tagWriteAccess)
        val playback = PlaybackBridges(applicationContext, messenger, connections)
        system.connectLibrary(audioPermission)
        playback.connectPlayer()
        system.connectFilesAndBackups()
        analysis.connectAnalysis()
        system.connectBattery()
        analysis.connectLyrics(lyricsFolderGrants, lyricsFolderPicker)
        playback.connectSoundAndCar()
        songFiles.connectTagEditor(coverPicker)
        songFiles.connectTrim(::setGestureExclusion)
        analysis.connectChords()
        songFiles.connectRescueAndExport()
        system.connectDisplayAndLanguage()
        songFiles.connectTrash(trashStore)
    }

    /** Inside [area] a swipe from the screen's side belongs to the app, not to Android's Back. */
    private fun setGestureExclusion(area: Rect) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        window.decorView.systemGestureExclusionRects = if (area.isEmpty) emptyList() else listOf(area)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        disconnectBridges()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @VisibleForTesting
    internal fun disconnectBridges() = connections.closeAll()

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (!audioPermission.onRequestPermissionsResult(requestCode)) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }

    // FlutterActivity is a plain Activity, so the ActivityResult API is not available.
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        val handled = exportFolderPicker.onActivityResult(requestCode, resultCode, data) ||
            lyricsFolderPicker.onActivityResult(requestCode, resultCode, data) ||
            tagWriteAccess.onActivityResult(requestCode, resultCode) ||
            coverPicker.onActivityResult(requestCode, resultCode, data) ||
            trashStore.onActivityResult(requestCode, resultCode)
        if (!handled) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
