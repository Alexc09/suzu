package dev.musicplayer.music_player.bridge.setup

import android.app.Activity
import android.content.Context
import android.os.Process
import androidx.work.WorkManager
import dev.musicplayer.music_player.backup.AutomaticBackupScheduler
import dev.musicplayer.music_player.backup.BackgroundBackupGate
import dev.musicplayer.music_player.battery.BatterySettingsOpener
import dev.musicplayer.music_player.battery.BatteryUseReader
import dev.musicplayer.music_player.bridge.AppLanguageBridge
import dev.musicplayer.music_player.bridge.AppLanguageHostApi
import dev.musicplayer.music_player.bridge.AutomaticBackupBridge
import dev.musicplayer.music_player.bridge.AutomaticBackupHostApi
import dev.musicplayer.music_player.bridge.BackupFolderBridge
import dev.musicplayer.music_player.bridge.BackupFolderHostApi
import dev.musicplayer.music_player.bridge.BatteryBridge
import dev.musicplayer.music_player.bridge.BatteryHostApi
import dev.musicplayer.music_player.bridge.BridgeConnections
import dev.musicplayer.music_player.bridge.ClosingTurn
import dev.musicplayer.music_player.bridge.ContrastBridge
import dev.musicplayer.music_player.bridge.ContrastEvents
import dev.musicplayer.music_player.bridge.ContrastHostApi
import dev.musicplayer.music_player.bridge.FullBackupBridge
import dev.musicplayer.music_player.bridge.FullBackupEvents
import dev.musicplayer.music_player.bridge.FullBackupHostApi
import dev.musicplayer.music_player.bridge.LibraryBridge
import dev.musicplayer.music_player.bridge.LibraryHostApi
import dev.musicplayer.music_player.bridge.PickedFileBridge
import dev.musicplayer.music_player.bridge.PickedFileHostApi
import dev.musicplayer.music_player.bridge.SongRestoreBridge
import dev.musicplayer.music_player.bridge.SongRestoreEvents
import dev.musicplayer.music_player.bridge.SongRestoreHostApi
import dev.musicplayer.music_player.bridge.SystemBridge
import dev.musicplayer.music_player.bridge.SystemHostApi
import dev.musicplayer.music_player.bridge.TimeToActBridge
import dev.musicplayer.music_player.bridge.TimeToActHostApi
import dev.musicplayer.music_player.fullbackup.FullBackupWork
import dev.musicplayer.music_player.library.ArtworkLoader
import dev.musicplayer.music_player.library.AudioPermission
import dev.musicplayer.music_player.library.MediaStoreScanner
import dev.musicplayer.music_player.system.BackupFolderFiles
import dev.musicplayer.music_player.system.ExportFolderPicker
import dev.musicplayer.music_player.system.ExportFolderWriter
import dev.musicplayer.music_player.system.HighContrastText
import dev.musicplayer.music_player.system.PickedFileCopies
import dev.musicplayer.music_player.system.TextFileSharer
import io.flutter.plugin.common.BinaryMessenger
import kotlin.concurrent.thread

/** What the app asks of the phone itself: its music list, folders, backups, battery and display settings. */
class SystemBridges(
    private val activity: Activity,
    private val messenger: BinaryMessenger,
    private val connections: BridgeConnections,
    private val exportFolderPicker: ExportFolderPicker,
) {
    private val context: Context = activity.applicationContext

    fun connectLibrary(audioPermission: AudioPermission) {
        LibraryHostApi.setUp(
            messenger,
            LibraryBridge(
                audioPermission,
                MediaStoreScanner(context.contentResolver),
                ArtworkLoader(context),
                exportFolderPicker,
            ),
        )
        connections.add(ClosingTurn.FIRST) { LibraryHostApi.setUp(messenger, null) }
    }

    fun connectFilesAndBackups() {
        SystemHostApi.setUp(
            messenger,
            SystemBridge(
                activity,
                exportFolderPicker,
                ExportFolderWriter(context.contentResolver),
                TextFileSharer(activity),
            ),
        )
        connections.add(ClosingTurn.FIRST) { SystemHostApi.setUp(messenger, null) }
        val pickedFiles = PickedFileCopies(context.contentResolver, activity.cacheDir)
        // Backup folder (milestone 4): backups and other files in the folder picked above.
        BackupFolderHostApi.setUp(
            messenger,
            BackupFolderBridge(BackupFolderFiles(context.contentResolver, pickedFiles)),
        )
        connections.add(ClosingTurn.FIRST) { BackupFolderHostApi.setUp(messenger, null) }
        thread(name = "picked-file-leftovers") { pickedFiles.deleteLeftovers() }
        PickedFileHostApi.setUp(messenger, PickedFileBridge(pickedFiles))
        connections.add(ClosingTurn.FIRST) { PickedFileHostApi.setUp(messenger, null) }
        // The background backup job skips its runs while this engine lives (BackgroundBackupGate).
        val backupGate = BackgroundBackupGate.inThisProcess
        backupGate.onScreenEngineStarted()
        AutomaticBackupHostApi.setUp(
            messenger,
            AutomaticBackupBridge(AutomaticBackupScheduler(WorkManager.getInstance(context)), backupGate),
        )
        connections.add(ClosingTurn.FIRST, release = backupGate::onScreenEngineStopped) {
            AutomaticBackupHostApi.setUp(messenger, null)
        }
        connectFullBackup()
    }

    /** A backup with all songs in it, and its songs back. The work belongs to the process and goes on without this screen. */
    private fun connectFullBackup() {
        val fullBackup = FullBackupBridge.create(context, FullBackupEvents(messenger))
        FullBackupHostApi.setUp(messenger, fullBackup)
        connections.add(ClosingTurn.FIRST, release = fullBackup::close) { FullBackupHostApi.setUp(messenger, null) }
        val songRestore = SongRestoreBridge.create(context, SongRestoreEvents(messenger))
        SongRestoreHostApi.setUp(messenger, songRestore)
        connections.add(ClosingTurn.FIRST, release = songRestore::close) { SongRestoreHostApi.setUp(messenger, null) }
        thread(name = "full-backup-leftovers") {
            // The app is starting, and nobody waits for this.
            Process.setThreadPriority(Process.THREAD_PRIORITY_BACKGROUND)
            FullBackupWork.jobs(context).tellOfEarlierRun()
        }
    }

    /** Battery helper (milestone 2). */
    fun connectBattery() {
        BatteryHostApi.setUp(messenger, BatteryBridge(BatteryUseReader(context), BatterySettingsOpener(activity)))
        connections.add(ClosingTurn.FIRST) { BatteryHostApi.setUp(messenger, null) }
    }

    fun connectDisplayAndLanguage() {
        val contrast = ContrastBridge(HighContrastText(context.contentResolver), ContrastEvents(messenger))
        ContrastHostApi.setUp(messenger, contrast)
        connections.add(release = contrast::release) { ContrastHostApi.setUp(messenger, null) }
        TimeToActHostApi.setUp(messenger, TimeToActBridge(context))
        connections.add { TimeToActHostApi.setUp(messenger, null) }
        AppLanguageHostApi.setUp(messenger, AppLanguageBridge(context))
        connections.add { AppLanguageHostApi.setUp(messenger, null) }
    }
}
