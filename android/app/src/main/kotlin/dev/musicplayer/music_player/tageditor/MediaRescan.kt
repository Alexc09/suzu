package dev.musicplayer.music_player.tageditor

import android.content.Context
import android.media.MediaScannerConnection
import android.util.Log
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import kotlin.coroutines.resume

/**
 * Has the media store read a changed file again, and waits for it (at most [timeoutMs]), so a
 * library rescan right after sees the new tags. A scan that can't start is only logged: the file is
 * changed by then, and a failure here must not make that look undone.
 */
class MediaRescan(private val context: Context, private val timeoutMs: Long = DEFAULT_TIMEOUT_MS) {
    suspend fun rescan(path: String) {
        withTimeoutOrNull(timeoutMs) {
            suspendCancellableCoroutine { continuation ->
                try {
                    MediaScannerConnection.scanFile(context, arrayOf(path), null) { _, _ ->
                        if (continuation.isActive) continuation.resume(Unit)
                    }
                } catch (e: RuntimeException) {
                    Log.w(TAG, "Couldn't have a changed file scanned", e)
                    continuation.resume(Unit)
                }
            }
        }
    }

    private companion object {
        const val TAG = "MediaRescan"
        const val DEFAULT_TIMEOUT_MS = 10_000L
    }
}
