package dev.musicplayer.music_player.system

import android.content.Context
import android.database.sqlite.SQLiteException
import android.util.Log
import androidx.startup.Initializer
import androidx.work.Configuration
import androidx.work.WorkManager
import java.util.concurrent.Executor

/**
 * Sets WorkManager up at the start of each process, in place of its own WorkManagerInitializer and with the same
 * defaults, but for two: when it can't open its database (the storage is full), at its start or when Android starts a
 * job later, it only says so in the log. By default it ends the app, maybe while music plays. No background work runs
 * then; the uses of WorkManager in this app cope with that ([workInfosOf], [onFailure]).
 */
class WorkManagerAtStart : Initializer<WorkManager> {
    override fun create(context: Context): WorkManager {
        WorkManager.initialize(context, configuration())
        return WorkManager.getInstance(context)
    }

    override fun dependencies(): List<Class<out Initializer<*>>> = emptyList()

    companion object {
        private const val TAG = "WorkManagerAtStart"

        internal fun configuration(): Configuration = Configuration.Builder()
            .setInitializationExceptionHandler { Log.e(TAG, "WorkManager could not start: no background work", it) }
            .setTaskExecutor(survivingDatabaseErrors(Configuration.Builder().build().taskExecutor))
            .build()

        /** WorkManager's own tasks, one after another: the next one runs also after one that failed. */
        private fun survivingDatabaseErrors(executor: Executor) = Executor { task ->
            executor.execute {
                try {
                    task.run()
                } catch (e: SQLiteException) {
                    Log.e(TAG, "WorkManager could not use its database", e)
                }
            }
        }
    }
}
