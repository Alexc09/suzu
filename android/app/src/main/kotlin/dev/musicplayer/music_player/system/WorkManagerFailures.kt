package dev.musicplayer.music_player.system

import android.util.Log
import androidx.work.Operation
import androidx.work.WorkInfo
import androidx.work.WorkManager
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executor
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.retryWhen

private const val TAG = "WorkManagerFailures"
private const val RETRY_MS = 30_000L

/**
 * The work with this name, now and after each change. While WorkManager can't read its database (the storage is full)
 * there is none, and this tries again every [RETRY_MS]: an error here would end the app.
 */
fun WorkManager.workInfosOf(uniqueWorkName: String): Flow<List<WorkInfo>> =
    getWorkInfosForUniqueWorkFlow(uniqueWorkName).retryWhen { error, _ ->
        Log.w(TAG, "The state of $uniqueWorkName can't be read", error)
        emit(emptyList())
        delay(RETRY_MS)
        true
    }

/** Calls [tell] on some thread when WorkManager could not do it. WorkManager itself says nothing then. */
fun Operation.onFailure(tell: (Throwable) -> Unit) {
    val directly = Executor(Runnable::run)
    result.addListener({ failure()?.let(tell) }, directly)
}

/** Waits for the end, so not on the main thread. Null when WorkManager did it. */
fun Operation.failure(): Throwable? =
    try {
        result.get()
        null
    } catch (e: ExecutionException) {
        e.cause ?: e
    }
