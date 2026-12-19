package dev.musicplayer.music_player.openfile

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Log

/** If the app that opened a file here could read that file itself. */
enum class SenderAccess {
    /** It could: Android checked it. */
    ALLOWED,

    /** It could not: it only guessed the address. */
    REFUSED,

    /** Android can't say. The file plays, but the media session, which any app can read, does not name it. */
    UNKNOWN,
}

/**
 * Keeps an app without the music permission from learning what the user's songs are called, by
 * opening guessed addresses here and reading the title from the media session.
 *
 * Most addresses this app can read only through the right that the sender passes on, and Android
 * lets nobody pass on a right they don't have. The others ([canReadWithoutSender]) need a check.
 */
object OpenedFileSender {
    private const val TAG = "OpenedFileSender"

    fun accessOf(activity: Activity, uri: Uri, openedFiles: OpenedFiles): SenderAccess {
        val ownFolders = activity.contentResolver.persistedUriPermissions.filter { it.isReadPermission }.map { it.uri }
        if (!canReadWithoutSender(uri, ownFolders) && !openedFiles.isOpen(uri)) return SenderAccess.ALLOWED
        // Before Android 15 an activity can't ask what its sender may read.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.VANILLA_ICE_CREAM) return SenderAccess.UNKNOWN
        return answerOf { activity.initialCaller.checkContentUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION) }
    }

    /**
     * Songs, with the music permission, and what lies in a place the user picked for this app
     * ([ownPlaces]). Such a right holds for every address that begins with the place's own.
     */
    fun canReadWithoutSender(uri: Uri, ownPlaces: List<Uri>): Boolean {
        // "10@media" is the provider "media" of Android user 10.
        if (uri.authority?.substringAfterLast('@') == MediaStore.AUTHORITY) return true
        return ownPlaces.any {
            it.authority == uri.authority && uri.pathSegments.take(it.pathSegments.size) == it.pathSegments
        }
    }

    /** [check] gives PackageManager.PERMISSION_GRANTED or PERMISSION_DENIED, as Android's own does. */
    fun answerOf(check: () -> Int): SenderAccess = try {
        if (check() == PackageManager.PERMISSION_GRANTED) SenderAccess.ALLOWED else SenderAccess.REFUSED
    } catch (e: SecurityException) {
        // This app can't read the file either, so it has nothing to tell. The reader says so to the user.
        Log.w(TAG, "The sender's access is not known: ${e.javaClass.simpleName}")
        SenderAccess.UNKNOWN
    } catch (e: IllegalArgumentException) {
        // Android kept no answer for this address.
        Log.w(TAG, "The sender's access is not known: ${e.javaClass.simpleName}")
        SenderAccess.UNKNOWN
    }
}
