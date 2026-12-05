package dev.musicplayer.music_player.lyrics

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import dev.musicplayer.music_player.system.ExportFolderPaths
import dev.musicplayer.music_player.system.PickerBusyException
import kotlinx.coroutines.CancellableContinuation
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume

/**
 * Shows the system folder picker (ACTION_OPEN_DOCUMENT_TREE) so the user can pick their music
 * folder, and keeps read-only access to it across restarts. Android 10 hides `.lrc` files
 * from the music permission; a picked folder is the only way to read them there without "All
 * files access". The activity forwards onActivityResult to [onActivityResult] (FlutterActivity
 * is a plain Activity, so the ActivityResult API is not available).
 */
class LyricsFolderPicker(private val activity: Activity, private val grants: LyricsFolderGrants) {
    private var pendingPick: CancellableContinuation<Uri?>? = null

    /** Whether the user picked a folder (the picker opens in the Music folder). */
    suspend fun pick(): Boolean {
        if (pendingPick != null) throw PickerBusyException()
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                putExtra(
                    DocumentsContract.EXTRA_INITIAL_URI,
                    DocumentsContract.buildDocumentUri(
                        ExportFolderPaths.EXTERNAL_STORAGE_AUTHORITY,
                        ExportFolderPaths.initialDocumentId(MUSIC_FOLDER),
                    ),
                )
            }
        }
        val treeUri = suspendCancellableCoroutine<Uri?> { continuation ->
            pendingPick = continuation
            continuation.invokeOnCancellation { pendingPick = null }
            activity.startActivityForResult(intent, REQUEST_CODE)
        } ?: return false
        activity.contentResolver.takePersistableUriPermission(treeUri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        grants.rememberLyricsFolder(treeUri)
        return true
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
        // Next to AudioPermission (4101) and ExportFolderPicker (4102).
        const val REQUEST_CODE = 4103
        const val MUSIC_FOLDER = "Music"
    }
}
