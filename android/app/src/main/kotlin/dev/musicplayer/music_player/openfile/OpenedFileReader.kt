package dev.musicplayer.music_player.openfile

import android.content.ContentResolver
import android.content.Context
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.OpenableColumns
import android.util.Log
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.withTimeoutOrNull

/** What can be read about an opened file. Texts are empty and numbers 0 when not known. */
data class OpenedFileFacts(
    /** False: the file is gone, or this app may not read it. */
    val canOpen: Boolean,
    /** Its id in MediaStore, when its address says so. */
    val mediaStoreId: Long?,
    val fileName: String,
    val sizeBytes: Long,
    val title: String = "",
    val artist: String = "",
    val album: String = "",
    val durationMs: Long = 0,
)

/** Reads [OpenedFileFacts]. Never throws for a bad file, and never keeps the user waiting long. */
class OpenedFileReader(private val context: Context, private val timeLimitMs: Long = TIME_LIMIT_MS) {
    // Reading a file can't be cancelled, so a read that takes too long goes on here, unused.
    private val reads = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    suspend fun read(uri: Uri): OpenedFileFacts =
        withTimeoutOrNull(timeLimitMs) { reads.async { readNow(uri) }.await() }
            // A file still on its way from the internet: the player waits for it itself.
            ?: OpenedFileFacts(canOpen = true, mediaStoreIdOf(uri), nameInAddress(uri), sizeBytes = 0)

    private fun readNow(uri: Uri): OpenedFileFacts {
        val (name, sizeBytes) = nameAndSize(uri)
        val facts = OpenedFileFacts(canOpen(uri), mediaStoreIdOf(uri), name ?: nameInAddress(uri), sizeBytes)
        return if (facts.canOpen) withTags(uri, facts) else facts
    }

    private fun canOpen(uri: Uri): Boolean = quietly("open", uri) {
        context.contentResolver.openAssetFileDescriptor(uri, "r")?.use { true }
    } ?: false

    private fun nameAndSize(uri: Uri): Pair<String?, Long> = quietly("ask the name of", uri) {
        context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)?.use {
            if (!it.moveToFirst()) return@use null
            val name = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            val size = it.getColumnIndex(OpenableColumns.SIZE)
            Pair(if (name < 0) null else it.getString(name), if (size < 0 || it.isNull(size)) 0L else it.getLong(size))
        }
    } ?: Pair(null, 0L)

    private fun withTags(uri: Uri, facts: OpenedFileFacts): OpenedFileFacts {
        val retriever = MediaMetadataRetriever()
        return try {
            quietly("read the tags of", uri) {
                retriever.setDataSource(context, uri)
                fun tag(key: Int) = retriever.extractMetadata(key)?.trim().orEmpty()
                facts.copy(
                    title = tag(MediaMetadataRetriever.METADATA_KEY_TITLE),
                    artist = tag(MediaMetadataRetriever.METADATA_KEY_ARTIST),
                    album = tag(MediaMetadataRetriever.METADATA_KEY_ALBUM),
                    durationMs = tag(MediaMetadataRetriever.METADATA_KEY_DURATION).toLongOrNull() ?: 0L,
                )
            } ?: facts
        } finally {
            retriever.release()
        }
    }

    /** The other app's provider answers these calls and can fail in any way it likes. */
    private fun <T> quietly(what: String, uri: Uri, read: () -> T?): T? = try {
        read()
    } catch (e: Exception) {
        // No address: it can hold the file's name.
        Log.w(TAG, "Could not $what an opened file of ${uri.authority}: ${e.javaClass.simpleName}")
        null
    }

    companion object {
        private const val TAG = "OpenedFileReader"
        private const val TIME_LIMIT_MS = 3_000L

        /** Volume names other than "internal" share one set of ids, the one the library scan reads. */
        private val MEDIA_STORE_PATH = Regex("/(?!internal/)[^/]+/(?:audio/media|file|downloads)/(\\d+)")

        fun mediaStoreIdOf(uri: Uri): Long? {
            if (uri.scheme != ContentResolver.SCHEME_CONTENT || uri.authority != "media") return null
            return MEDIA_STORE_PATH.matchEntire(uri.path.orEmpty())?.groupValues?.get(1)?.toLongOrNull()
        }

        private fun nameInAddress(uri: Uri): String = uri.lastPathSegment.orEmpty().substringAfterLast('/')
    }
}
