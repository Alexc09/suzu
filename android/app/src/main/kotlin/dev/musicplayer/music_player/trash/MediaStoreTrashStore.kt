package dev.musicplayer.music_player.trash

import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Process
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import dev.musicplayer.music_player.system.PickerBusyException
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume

/**
 * [TrashStore] on the media store (Android 11+). The prompt is `MediaStore.createTrashRequest`,
 * one for up to 2000 files; the activity forwards onActivityResult here (FlutterActivity is a
 * plain Activity, so the ActivityResult API is not available).
 */
class MediaStoreTrashStore(private val activity: Activity) : TrashStore {
    private var pendingPrompt: CancellableContinuation<Boolean>? = null

    override fun isTrashed(mediaStoreId: Long): Boolean? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        val args = Bundle().apply {
            // Trashed files are hidden from queries unless asked for.
            putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_INCLUDE)
        }
        activity.contentResolver.query(uriOf(mediaStoreId), arrayOf(MediaStore.MediaColumns.IS_TRASHED), args, null)
            ?.use { cursor ->
                if (!cursor.moveToFirst()) return null
                return cursor.getInt(0) == 1
            }
        return null
    }

    override fun canChangeWithoutAsking(mediaStoreId: Long): Boolean =
        activity.checkUriPermission(
            uriOf(mediaStoreId),
            Process.myPid(),
            Process.myUid(),
            Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
        ) == PackageManager.PERMISSION_GRANTED

    override fun setTrashed(mediaStoreId: Long, trashed: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val values = ContentValues().apply { put(MediaStore.MediaColumns.IS_TRASHED, if (trashed) 1 else 0) }
        return try {
            activity.contentResolver.update(uriOf(mediaStoreId), values, null) > 0
        } catch (e: SecurityException) {
            // The grant was taken back: the caller asks the user instead.
            false
        }
    }

    override suspend fun askToSetTrashed(mediaStoreIds: List<Long>, trashed: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        var allowed = true
        for (chunk in mediaStoreIds.chunked(MAX_URIS_PER_REQUEST)) {
            if (!prompt(chunk, trashed)) allowed = false
        }
        return allowed
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private suspend fun prompt(mediaStoreIds: List<Long>, trashed: Boolean): Boolean = withContext(Dispatchers.Main) {
        if (pendingPrompt != null) throw PickerBusyException()
        val request = MediaStore.createTrashRequest(activity.contentResolver, mediaStoreIds.map(::uriOf), trashed)
        suspendCancellableCoroutine { continuation ->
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

    private fun uriOf(mediaStoreId: Long) =
        ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, mediaStoreId)

    private companion object {
        // Next to AudioPermission (4101), ExportFolderPicker (4102), LyricsFolderPicker (4103)
        // and TagWriteAccess (4104).
        const val REQUEST_CODE = 4105

        // Apps targeting Android 16 may send at most 2000 uris per request (MediaStore docs).
        const val MAX_URIS_PER_REQUEST = 2000
    }
}
