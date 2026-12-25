package dev.musicplayer.music_player.openfile

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.widget.Toast
import dev.musicplayer.music_player.MainActivity
import dev.musicplayer.music_player.R
import dev.musicplayer.music_player.extras.OpenRequests
import dev.musicplayer.music_player.language.AppLanguage

/**
 * What another app starts with "Open with › Suzu". It shows nothing: it notes the file and brings
 * the one [MainActivity] to the front. MainActivity does not take these intents itself, because a
 * second one, with its own Flutter engine, would start inside the other app's task.
 *
 * Exported, so nothing but the file's address is read from the intent.
 */
class OpenFileActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val uri = intent?.takeIf { it.action == Intent.ACTION_VIEW }?.data
        val openedFiles = OpenedFiles.inThisProcess(this)
        val access = uri?.takeIf { mayOpen(it, packageName) }?.let { OpenedFileSender.accessOf(this, it, openedFiles) }
        if (uri != null && access != null && access != SenderAccess.REFUSED) {
            val songId = openedFiles.add(uri, hidesDetails = access == SenderAccess.UNKNOWN)
            OpenRequests.inThisProcess.request(OpenRequests.fileOf(songId))
            startActivity(
                Intent(this, MainActivity::class.java).addFlags(
                    // The running MainActivity, also from under a system page it opened.
                    Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP,
                ),
            )
        } else {
            Toast.makeText(applicationContext, AppLanguage.inThisProcess(this).text(R.string.open_file_not_possible), Toast.LENGTH_LONG).show()
        }
        // Before onResume, as Theme.NoDisplay asks.
        finish()
    }

    companion object {
        /**
         * Only another app's content: URI. A file: path could name this app's own private files, and
         * so could a URI of its own providers: the app may read those, the other app may not.
         */
        fun mayOpen(uri: Uri, ownPackage: String): Boolean {
            if (uri.scheme != "content") return false
            // "10@media" is the provider "media" of Android user 10.
            val provider = uri.authority?.substringAfterLast('@').orEmpty()
            return provider.isNotEmpty() && provider != ownPackage && !provider.startsWith("$ownPackage.")
        }
    }
}
