package dev.musicplayer.music_player.backup

import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update

/**
 * Keeps the background backup and the app's screen apart. Both read and write the whole
 * settings file (settings.json) and the screen keeps a copy in memory, so they must not run at
 * once: the job skips its run while a screen engine is alive (the screen's own automatic
 * backup covers that time), and a screen that starts during a run waits for it before reading
 * its settings (`waitForBackgroundBackup`, called by `main`).
 */
class BackgroundBackupGate {
    private data class State(val screenEngineCount: Int = 0, val isBackupRunning: Boolean = false)

    private val state = MutableStateFlow(State())

    fun onScreenEngineStarted() = state.update { it.copy(screenEngineCount = it.screenEngineCount + 1) }

    fun onScreenEngineStopped() = state.update { it.copy(screenEngineCount = maxOf(0, it.screenEngineCount - 1)) }

    /** True when the job may run now; it must then call [finishBackup]. */
    fun tryStartBackup(): Boolean {
        var isStarted = false
        state.update {
            isStarted = it.screenEngineCount == 0 && !it.isBackupRunning
            if (isStarted) it.copy(isBackupRunning = true) else it
        }
        return isStarted
    }

    fun finishBackup() = state.update { it.copy(isBackupRunning = false) }

    /** Returns once no background backup is running. */
    suspend fun awaitNoBackup() {
        state.first { !it.isBackupRunning }
    }

    companion object {
        /** One per process: WorkManager runs the job in the app's process. */
        val inThisProcess = BackgroundBackupGate()
    }
}
