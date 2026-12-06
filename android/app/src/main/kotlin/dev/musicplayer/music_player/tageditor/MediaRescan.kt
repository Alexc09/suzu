package dev.musicplayer.music_player.tageditor

import android.content.Context
import android.media.MediaScannerConnection
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import kotlin.coroutines.resume

/**
 * Has the media store read a changed file again, and waits for it (at most [timeoutMs]), so a
 * library rescan right after sees the new tags.
 */
class MediaRescan(private val context: Context, private val timeoutMs: Long = DEFAULT_TIMEOUT_MS) {
    suspend fun rescan(path: String) {
        withTimeoutOrNull(timeoutMs) {
            suspendCancellableCoroutine { continuation ->
                MediaScannerConnection.scanFile(context, arrayOf(path), null) { _, _ ->
                    if (continuation.isActive) continuation.resume(Unit)
                }
            }
        }
    }

    private companion object {
        const val DEFAULT_TIMEOUT_MS = 10_000L
    }
}
