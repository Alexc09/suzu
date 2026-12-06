package dev.musicplayer.music_player.trash

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.provider.Settings

/**
 * Android 12's "Media management" special app access (`MANAGE_MEDIA`). While the user has it on,
 * `MediaStore.createTrashRequest` moves files in and out of the trash without Android's prompt
 * (developer.android.com › Access media files from shared storage › Media management
 * permission), so [MediaStoreTrashStore] needs no other path: Android itself skips the dialog.
 * Declaring the permission is not enough; only the user can turn it on, on the system page
 * [openSettings] shows.
 */
class MediaManagement(private val activity: Activity, private val sdkInt: Int = Build.VERSION.SDK_INT) {
    enum class Access { NOT_AVAILABLE, OFF, ON }

    fun access(): Access = when {
        sdkInt < Build.VERSION_CODES.S -> Access.NOT_AVAILABLE
        MediaStore.canManageMedia(activity) -> Access.ON
        else -> Access.OFF
    }

    /**
     * Opens the system page for this app. Some builds may lack it, so this falls back to the
     * app's page in the Settings app ("Special app access" is reachable from there).
     */
    fun openSettings() {
        check(sdkInt >= Build.VERSION_CODES.S) { "Media management needs Android 12 or newer" }
        val packageUri = Uri.fromParts(PACKAGE_SCHEME, activity.packageName, null)
        val intents = listOf(
            Intent(Settings.ACTION_REQUEST_MANAGE_MEDIA, packageUri),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri),
        )
        for (intent in intents) {
            try {
                activity.startActivity(intent)
                return
            } catch (e: ActivityNotFoundException) {
                // This build has no such screen; try the next one.
            }
        }
        throw ActivityNotFoundException("No settings screen could be opened")
    }

    private companion object {
        const val PACKAGE_SCHEME = "package"
    }
}
