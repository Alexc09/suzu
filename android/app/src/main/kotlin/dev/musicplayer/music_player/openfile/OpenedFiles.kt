package dev.musicplayer.music_player.openfile

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log

/** Keeps this app's right to read a file that another app handed over, and gives it back. */
interface FileAccess {
    fun keep(uri: Uri)
    fun giveBack(uri: Uri)
}

/**
 * The right to read that comes with the other app's "open" ends with the activity that got it. So
 * the app grants it to itself once more, which lasts until it is taken back (or the phone restarts):
 * the file plays on with the screen closed.
 */
class OwnFileAccess(private val context: Context) : FileAccess {
    override fun keep(uri: Uri) {
        try {
            context.grantUriPermission(context.packageName, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        } catch (e: SecurityException) {
            // Nothing to pass on. If the file can't be read either, the app says so (OpenedFileReader).
            Log.w(TAG, "No lasting access to the opened file: ${e.message}")
        }
    }

    override fun giveBack(uri: Uri) {
        try {
            context.revokeUriPermission(context.packageName, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        } catch (e: SecurityException) {
            Log.w(TAG, "Access to the opened file not given back: ${e.message}")
        }
    }

    private companion object {
        const val TAG = "OpenedFiles"
    }
}

/**
 * The files that other apps asked this app to open, for as long as they may play. Each gets a song
 * id below zero, so it can't be mixed up with a library song (those count up from 1). Only
 * [OpenFileActivity] adds files, so a media controller can't make the player open a URI of its
 * choosing (as with KnownSongs). In memory only: a queue with such a file is never saved either.
 */
class OpenedFiles(private val access: FileAccess) {
    private class Entry(val uri: Uri, val hidesDetails: Boolean, val isQueued: Boolean)

    private val entries = HashMap<Long, Entry>()
    private var lastId = 0L
    private var hiddenSongIds = emptySet<Long>()

    /**
     * Returns the file's song id. An earlier file that was never queued is forgotten.
     * [hidesDetails]: the media session must not name it ([SenderAccess.UNKNOWN]).
     */
    @Synchronized
    fun add(uri: Uri, hidesDetails: Boolean): Long {
        access.keep(uri)
        val id = --lastId
        entries[id] = Entry(uri, hidesDetails, isQueued = false)
        forget { songId, entry -> songId != id && !entry.isQueued }
        return id
    }

    @Synchronized
    fun uriOf(songId: Long): Uri? = entries[songId]?.uri

    @Synchronized
    fun isOpen(uri: Uri): Boolean = entries.values.any { it.uri == uri }

    /**
     * [songIds] are about to become the queue: because file [openedFileId] was opened (it may be a
     * library song), or null for any other reason.
     */
    @Synchronized
    fun onQueueStarts(songIds: Collection<Long>, openedFileId: Long?) {
        // A file that is already forgotten: nobody knows any more, so it is hidden.
        val isHidden = openedFileId != null && entries[openedFileId]?.hidesDetails != false
        // In any other queue only the files themselves stay hidden: such a queue can still hold one, as when
        // the song playing before it was deleted.
        hiddenSongIds = songIds.filterTo(mutableSetOf()) { isHidden || entries[it]?.hidesDetails == true }
    }

    /**
     * As [onQueueStarts], for a queue that takes the place of [before]. The same songs set again
     * without playing (a song in it was trimmed, so its file is read anew) are still the same queue:
     * what was hidden stays hidden.
     */
    fun onQueueReplaced(before: List<Long?>, songIds: List<Long>, openedFileId: Long?, isPlayed: Boolean) {
        if (openedFileId == null && !isPlayed && songIds == before) return
        onQueueStarts(songIds, openedFileId)
    }

    /** True for the queue of an opened file that the media session, which any app can read, must not name. */
    @Synchronized
    fun hidesDetailsOf(songId: Long): Boolean = songId in hiddenSongIds

    /** The queue was replaced by [songIds]: files that left it are forgotten. */
    @Synchronized
    fun onQueueSet(songIds: Collection<Long>) {
        for (songId in songIds) entries.computeIfPresent(songId) { _, entry -> Entry(entry.uri, entry.hidesDetails, isQueued = true) }
        forget { songId, entry -> entry.isQueued && songId !in songIds }
    }

    private fun forget(isGone: (songId: Long, entry: Entry) -> Boolean) {
        val gone = entries.filter { (songId, entry) -> isGone(songId, entry) }
        entries -= gone.keys
        val stillUsed = entries.values.map { it.uri }.toSet()
        gone.values.map { it.uri }.distinct().filter { it !in stillUsed }.forEach(access::giveBack)
    }

    companion object {
        @Volatile
        private var instance: OpenedFiles? = null

        /** One per process: the activity, the bridge and the playback service share it. */
        fun inThisProcess(context: Context): OpenedFiles = instance ?: synchronized(this) {
            instance ?: OpenedFiles(OwnFileAccess(context.applicationContext)).also { instance = it }
        }

        fun isOpenedFile(songId: Long): Boolean = songId < 0
    }
}
