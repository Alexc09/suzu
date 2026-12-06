package dev.musicplayer.music_player.tageditor

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.MediaStore
import dev.musicplayer.music_player.system.PickerBusyException
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Asks the user to let the app change song files (Android 11+, `MediaStore.createWriteRequest`,
 * one system prompt for many files). Songs the app may already change are not asked again. The
 * grant lasts as long as the activity. The activity forwards onActivityResult here (FlutterActivity
 * is a plain Activity, so the ActivityResult API is not available).
 */
class TagWriteAccess(private val activity: Activity) {
    private var pendingPrompt: CancellableContinuation<Boolean>? = null

    /** Whether the app may now change every one of [uris]. */
    suspend fun request(uris: List<Uri>): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val missing = uris.filterNot(::isGranted)
        for (chunk in missing.chunked(MAX_URIS_PER_REQUEST)) {
            if (!prompt(chunk)) return false
        }
        return true
    }

    fun isGranted(uri: Uri): Boolean =
        activity.checkUriPermission(uri, Process.myPid(), Process.myUid(), Intent.FLAG_GRANT_WRITE_URI_PERMISSION) ==
            PackageManager.PERMISSION_GRANTED

    private suspend fun prompt(uris: List<Uri>): Boolean {
        if (pendingPrompt != null) throw PickerBusyException()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val request = MediaStore.createWriteRequest(activity.contentResolver, uris)
        return suspendCancellableCoroutine { continuation ->
            pendingPrompt = continuation
            continuation.invokeOnCancellation { pendingPrompt = null }
            activity.startIntentSenderForResult(request.intentSender, REQUEST_CODE, null, 0, 0, 0)
        }
    }

    /** Returns true when the result belonged to this class. */
    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val prompt = pendingPrompt ?: return true
        pendingPrompt = null
        prompt.resume(resultCode == Activity.RESULT_OK)
        return true
    }

    private companion object {
        // Next to AudioPermission (4101), ExportFolderPicker (4102) and LyricsFolderPicker (4103).
        const val REQUEST_CODE = 4104

        // Apps targeting Android 16 may send at most 2000 uris per request (MediaStore docs).
        const val MAX_URIS_PER_REQUEST = 2000
    }
}
