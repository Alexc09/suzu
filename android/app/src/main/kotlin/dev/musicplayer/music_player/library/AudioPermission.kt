package dev.musicplayer.music_player.library

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Asks for the audio permission (and, from Android 13, the notification permission for the
 * playback notification) through the Flutter activity. The activity forwards
 * onRequestPermissionsResult to [onRequestPermissionsResult].
 */
class AudioPermission(private val activity: Activity) {
    private var pendingRequest: CancellableContinuation<Boolean>? = null

    fun isGranted(): Boolean = isGranted(activity)

    /** Returns whether the audio permission is granted after the system dialog. */
    suspend fun request(): Boolean {
        check(pendingRequest == null) { "A permission request is already showing" }
        val wanted = buildList {
            add(audioPermission())
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                add(Manifest.permission.POST_NOTIFICATIONS)
            }
        }
        val missing = wanted.filter {
            activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
        }
        if (missing.isEmpty()) return true
        return suspendCancellableCoroutine { continuation ->
            pendingRequest = continuation
            continuation.invokeOnCancellation { pendingRequest = null }
            activity.requestPermissions(missing.toTypedArray(), REQUEST_CODE)
        }
    }

    /** Returns true when the result belonged to this class. */
    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val request = pendingRequest ?: return true
        pendingRequest = null
        request.resume(isGranted())
        return true
    }

    companion object {
        /** Also for code without an activity (the background analysis worker). */
        fun isGranted(context: Context): Boolean =
            context.checkSelfPermission(audioPermission()) == PackageManager.PERMISSION_GRANTED

        private fun audioPermission(): String =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                Manifest.permission.READ_MEDIA_AUDIO
            } else {
                Manifest.permission.READ_EXTERNAL_STORAGE
            }

        private const val REQUEST_CODE = 4101
    }
}
