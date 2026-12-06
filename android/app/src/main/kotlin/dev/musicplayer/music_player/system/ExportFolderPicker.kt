package dev.musicplayer.music_player.system

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume

/** Thrown when the folder picker is asked to open while it is already showing. */
class PickerBusyException : IllegalStateException("The folder picker is already showing")

/**
 * Shows the system folder picker (ACTION_OPEN_DOCUMENT_TREE) through the Flutter activity and
 * keeps read and write access to the picked folder across restarts. The activity forwards
 * onActivityResult to [onActivityResult]. FlutterActivity is a plain Activity, so the
 * ActivityResult API is not available.
 */
class ExportFolderPicker(private val activity: Activity) {
    private var pendingPick: CancellableContinuation<Uri?>? = null

    /**
     * The picked tree URI, or null when the user cancelled. The start folder is made first when
     * it is missing (see [PickerStartFolder]). With [keepAccess] false (music places: only the
     * folder's name is needed) no lasting access is requested or taken.
     */
    suspend fun pick(initialRelativePath: String?, keepAccess: Boolean = true): Uri? {
        if (pendingPick != null) throw PickerBusyException()
        if (initialRelativePath != null) {
            withContext(Dispatchers.IO) {
                @Suppress("DEPRECATION") // Only the path of phone storage is needed here.
                PickerStartFolder.ensureExists(Environment.getExternalStorageDirectory(), initialRelativePath)
            }
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            if (keepAccess) {
                addFlags(ACCESS_FLAGS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            }
            if (initialRelativePath != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                putExtra(
                    DocumentsContract.EXTRA_INITIAL_URI,
                    DocumentsContract.buildDocumentUri(
                        ExportFolderPaths.EXTERNAL_STORAGE_AUTHORITY,
                        ExportFolderPaths.initialDocumentId(initialRelativePath),
                    ),
                )
            }
        }
        val treeUri = suspendCancellableCoroutine<Uri?> { continuation ->
            pendingPick = continuation
            continuation.invokeOnCancellation { pendingPick = null }
            activity.startActivityForResult(intent, REQUEST_CODE)
        } ?: return null
        if (keepAccess) activity.contentResolver.takePersistableUriPermission(treeUri, ACCESS_FLAGS)
        return treeUri
    }

    /** Returns true when the result belonged to this class. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val pick = pendingPick ?: return true
        pendingPick = null
        pick.resume(if (resultCode == Activity.RESULT_OK) data?.data else null)
        return true
    }

    private companion object {
        const val REQUEST_CODE = 4102
        const val ACCESS_FLAGS = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
    }
}
