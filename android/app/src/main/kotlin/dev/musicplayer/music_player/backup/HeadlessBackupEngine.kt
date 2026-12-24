package dev.musicplayer.music_player.backup

import android.content.Context
import dev.musicplayer.music_player.analysis.job.AnalysisJobRepository
import dev.musicplayer.music_player.bridge.BackgroundBackupJobHostApi
import dev.musicplayer.music_player.bridge.BackgroundBackupOutcome
import dev.musicplayer.music_player.bridge.BackupFolderBridge
import dev.musicplayer.music_player.bridge.BackupFolderHostApi
import dev.musicplayer.music_player.bridge.SoundBridge
import dev.musicplayer.music_player.bridge.SoundEvents
import dev.musicplayer.music_player.bridge.SoundHostApi
import dev.musicplayer.music_player.sound.Media3ReplayGainReader
import dev.musicplayer.music_player.sound.SongLoudnessStore
import dev.musicplayer.music_player.sound.SongTempoStore
import dev.musicplayer.music_player.sound.SoundEngine
import dev.musicplayer.music_player.system.BackupFolderFiles
import dev.musicplayer.music_player.system.PickedFileCopies
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.withContext

/**
 * Runs the app's own backup code (`backgroundBackupMain` in lib/main.dart, the same code as
 * Settings › Backup) in a Flutter engine with no screen, so the background backup file is the
 * same as one made in the app. The engine gets the plugins (FlutterEngine registers them) and
 * only the bridges the backup uses: the backup folder (a persisted Storage Access Framework
 * grant, which works without an activity) and the sound settings it saves.
 */
class HeadlessBackupEngine(context: Context) : BackgroundBackupRunner {
    private val context = context.applicationContext

    override suspend fun run(): BackgroundBackupOutcome {
        val finished = CompletableDeferred<BackgroundBackupOutcome>()
        // Flutter engines are made and destroyed on the main thread.
        val running = withContext(Dispatchers.Main) { start(finished) }
        try {
            return finished.await()
        } finally {
            withContext(NonCancellable + Dispatchers.Main) {
                running.sound.release()
                running.engine.destroy()
            }
        }
    }

    private class Running(val engine: FlutterEngine, val sound: SoundBridge)

    private fun start(finished: CompletableDeferred<BackgroundBackupOutcome>): Running {
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(context)
        loader.ensureInitializationComplete(context, null)
        val engine = FlutterEngine(context)
        val messenger = engine.dartExecutor.binaryMessenger
        val folderFiles =
            BackupFolderFiles(context.contentResolver, PickedFileCopies(context.contentResolver, context.cacheDir))
        BackupFolderHostApi.setUp(messenger, BackupFolderBridge(folderFiles))
        val sound = SoundBridge(
            SoundEngine.inThisProcess(context),
            SoundEvents(messenger),
            SongLoudnessStore.inThisProcess(context),
            SongTempoStore.of(context),
            Media3ReplayGainReader(context),
            AnalysisJobRepository.get(context).state,
        )
        SoundHostApi.setUp(messenger, sound)
        BackgroundBackupJobHostApi.setUp(
            messenger,
            object : BackgroundBackupJobHostApi {
                override fun reportFinished(outcome: BackgroundBackupOutcome) {
                    finished.complete(outcome)
                }
            },
        )
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), DART_ENTRY_POINT),
        )
        return Running(engine, sound)
    }

    private companion object {
        /** A top-level function in lib/main.dart, kept by `@pragma('vm:entry-point')`. */
        const val DART_ENTRY_POINT = "backgroundBackupMain"
    }
}
