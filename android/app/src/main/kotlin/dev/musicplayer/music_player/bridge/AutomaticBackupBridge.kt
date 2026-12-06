package dev.musicplayer.music_player.bridge

import dev.musicplayer.music_player.backup.AutomaticBackupScheduler
import dev.musicplayer.music_player.backup.BackgroundBackupGate

/** Settings › Backup's automatic backup, for the app's screen. */
class AutomaticBackupBridge(
    private val scheduler: AutomaticBackupScheduler,
    private val gate: BackgroundBackupGate,
) : AutomaticBackupHostApi {
    override fun setAutomaticBackup(isOn: Boolean) = scheduler.apply(isOn)

    override suspend fun waitForBackgroundBackup() = gate.awaitNoBackup()
}
