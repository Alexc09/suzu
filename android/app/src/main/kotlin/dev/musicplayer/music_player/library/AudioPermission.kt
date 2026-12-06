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
 * Asks for the audio permission, and separately (from Android 13) the notification permission
 * for the analysis progress notification, through the Flutter activity. Onboarding asks for music
 * first, as its page says, and for notifications only when the user turns song analysis on
 * (review R2-E05). The activity forwards onRequestPermissionsResult to [onRequestPermissionsResult].
 */
class AudioPermission(private val activity: Activity) {
    private var pendingRequest: CancellableContinuation<Boolean>? = null
    private var pendingPermission: String? = null

    fun isGranted(): Boolean = isGranted(activity)

    /** Returns whether the audio permission is granted after the system dialog. */
    suspend fun request(): Boolean = requestOne(audioPermission())

    /** Returns whether notifications may be shown after the system dialog (always below 13). */
    suspend fun requestNotifications(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            requestOne(Manifest.permission.POST_NOTIFICATIONS)
        } else {
            true
        }

    private suspend fun requestOne(permission: String): Boolean {
        check(pendingRequest == null) { "A permission request is already showing" }
        if (activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) {
            return true
        }
        return suspendCancellableCoroutine { continuation ->
            pendingRequest = continuation
            pendingPermission = permission
            continuation.invokeOnCancellation {
                pendingRequest = null
                pendingPermission = null
            }
            activity.requestPermissions(arrayOf(permission), REQUEST_CODE)
        }
    }

    /** Returns true when the result belonged to this class. */
    fun onRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val request = pendingRequest ?: return true
        val permission = pendingPermission ?: audioPermission()
        pendingRequest = null
        pendingPermission = null
        request.resume(
            activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED,
        )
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
