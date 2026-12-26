package dev.musicplayer.music_player.backup

import android.util.Log
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import dev.musicplayer.music_player.system.onFailure
import java.util.concurrent.TimeUnit

/**
 * Keeps WorkManager's daily background backup check in step with Settings › Backup. The check
 * runs once a day whatever the schedule (daily or weekly): the app's own rule
 * (`isAutomaticBackupDue`, calendar days since the last backup) decides whether it makes one,
 * so a backup made in the app in between is counted and the rule lives in one place.
 */
class AutomaticBackupScheduler(private val workManager: WorkManager) {
    /** [isOn]: automatic backup is on and a folder is picked. */
    fun apply(isOn: Boolean) {
        if (!isOn) {
            workManager.cancelUniqueWork(WORK_NAME).onFailure { Log.w(TAG, "The daily check was not cancelled", it) }
            return
        }
        val request = PeriodicWorkRequestBuilder<AutomaticBackupWorker>(CHECK_EVERY_HOURS, TimeUnit.HOURS)
            // Charging is not needed: a backup is a few seconds of work.
            .setConstraints(Constraints.Builder().setRequiresBatteryNotLow(true).build())
            .build()
        // UPDATE keeps the time of the next check when the app sends the same setting again at
        // every start, and replaces the request when it changes.
        workManager.enqueueUniquePeriodicWork(WORK_NAME, ExistingPeriodicWorkPolicy.UPDATE, request)
            // The app sends the setting again at its next start.
            .onFailure { Log.w(TAG, "The daily check was not scheduled", it) }
    }

    companion object {
        private const val TAG = "AutomaticBackupScheduler"
        const val WORK_NAME = "automatic-backup"
        const val CHECK_EVERY_HOURS = 24L
    }
}
