package dev.musicplayer.music_player.backup

import android.content.Context
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import dev.musicplayer.music_player.bridge.BackgroundBackupOutcome
import kotlinx.coroutines.withTimeoutOrNull

/** Runs the app's backup code once while the app is closed, if one is due. */
fun interface BackgroundBackupRunner {
    suspend fun run(): BackgroundBackupOutcome
}

/**
 * The daily background backup check ([AutomaticBackupScheduler]). Skipped while the app's
 * screen is open, because the screen makes its own automatic backup ([BackgroundBackupGate]).
 * Always succeeds: a failed backup is recorded by the Dart side and shown on Settings › Backup,
 * and the next check is the next day.
 */
class AutomaticBackupWorker(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
    override suspend fun doWork(): Result {
        val gate = BackgroundBackupGate.inThisProcess
        if (!gate.tryStartBackup()) {
            Log.i(TAG, "The app is open, so it makes its own automatic backup")
            return Result.success()
        }
        try {
            val outcome = withTimeoutOrNull(RUN_LIMIT_MS) { runnerFactory(applicationContext).run() }
            Log.i(TAG, "Background backup: ${outcome ?: "no answer within $RUN_LIMIT_MS ms"}")
        } finally {
            gate.finishBackup()
        }
        return Result.success()
    }

    companion object {
        private const val TAG = "AutomaticBackupWorker"

        /** Well inside WorkManager's 10-minute limit; a backup takes seconds. */
        const val RUN_LIMIT_MS = 5 * 60 * 1000L

        /** Swappable for tests (a seam); the app runs the Dart backup in an engine with no screen. */
        var runnerFactory: (Context) -> BackgroundBackupRunner = ::HeadlessBackupEngine
    }
}
