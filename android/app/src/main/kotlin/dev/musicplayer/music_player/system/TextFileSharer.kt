package dev.musicplayer.music_player.system

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import java.io.File

/**
 * Shares text files through the system share sheet. The files are written to a cache folder and
 * handed out through a FileProvider with read access for the receiving app only.
 */
class TextFileSharer(private val activity: Activity) {
    private val shareFolder: File get() = File(activity.cacheDir, SHARE_FOLDER_NAME)

    /** Blocking file work: call off the main thread. Returns the content URIs to share. */
    fun writeToShareFolder(files: List<NamedText>): List<Uri> {
        // Files from an earlier share are no longer needed: the receiving app has read them.
        shareFolder.deleteRecursively()
        if (!shareFolder.mkdirs()) {
            throw ExportWriteFailedException("Could not create the share folder", emptyList())
        }
        val writtenFileNames = mutableListOf<String>()
        return files.map { file ->
            val target = File(shareFolder, file.fileName)
            try {
                target.writeText(file.utf8Text, Charsets.UTF_8)
            } catch (e: java.io.IOException) {
                throw ExportWriteFailedException("Could not write ${file.fileName}: ${e.message}", writtenFileNames, e)
            }
            writtenFileNames += file.fileName
            FileProvider.getUriForFile(activity, authority(), target)
        }
    }

    /** Opens the share sheet. Call on the main thread. */
    fun openShareSheet(fileUris: List<Uri>) {
        require(fileUris.isNotEmpty()) { "There must be at least one file to share" }
        val send = if (fileUris.size == 1) {
            Intent(Intent.ACTION_SEND).putExtra(Intent.EXTRA_STREAM, fileUris.single())
        } else {
            Intent(Intent.ACTION_SEND_MULTIPLE).putParcelableArrayListExtra(Intent.EXTRA_STREAM, ArrayList(fileUris))
        }
        send.type = SHARE_MIME_TYPE
        // ClipData carries the read grant through the chooser to the app the user picks.
        send.clipData = ClipData.newRawUri(null, fileUris.first()).apply {
            fileUris.drop(1).forEach { addItem(ClipData.Item(it)) }
        }
        send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // A null title lets Android show its own, translated wording.
        activity.startActivity(Intent.createChooser(send, null))
    }

    private fun authority(): String = activity.packageName + AUTHORITY_SUFFIX

    private companion object {
        /** Must match the cache-path in res/xml/shared_text_files_paths.xml. */
        const val SHARE_FOLDER_NAME = "shared-text-files"

        /** Must match the provider's authorities in AndroidManifest.xml. */
        const val AUTHORITY_SUFFIX = ".sharedtextfiles"

        /**
         * text/plain rather than audio/x-mpegurl for playlists: more apps accept it (mail, chat,
         * notes, Drive), and the files are plain UTF-8 text. The provider still reports each
         * file's own type from its extension.
         */
        const val SHARE_MIME_TYPE = "text/plain"
    }
}
