package dev.musicplayer.music_player.playback

import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CopyOnWriteArraySet

/**
 * The version of each song's cover, for the addresses under which the notification, the lock
 * screen, the widgets and the car load it. They keep a picture for as long as its address stays the
 * same, so a song whose file changed needs a new one, and only such a song.
 *
 * The version is when the file last changed, as the app's last scan read it, and how often the app
 * found or made another cover since this process started: the song can show the picture of another
 * file of its album, a changed file can keep its date, and a save shows before the next scan.
 */
class CoverVersions {
    private val modifiedSecById = ConcurrentHashMap<Long, Long>()
    private val changesById = ConcurrentHashMap<Long, Int>()
    private val listeners = CopyOnWriteArraySet<() -> Unit>()

    /** Told on the caller's thread, once for each [onCoversChanged]. */
    fun addListener(listener: () -> Unit) {
        listeners.add(listener)
    }

    fun removeListener(listener: () -> Unit) {
        listeners.remove(listener)
    }

    fun remember(mediaStoreId: Long, modifiedSec: Long) {
        modifiedSecById[mediaStoreId] = modifiedSec
    }

    /** The song's tags or cover were written, and MediaStore has read the file again. */
    fun onTagsSaved(mediaStoreId: Long) {
        raise(mediaStoreId)
    }

    /** These songs may show another cover now; every other song keeps its address. */
    fun onCoversChanged(mediaStoreIds: Collection<Long>) {
        if (mediaStoreIds.isEmpty()) return
        mediaStoreIds.forEach(::raise)
        listeners.forEach { it() }
    }

    private fun raise(mediaStoreId: Long) {
        changesById.merge(mediaStoreId, 1, Int::plus)
    }

    /** Null while nothing is known of the file. */
    fun of(mediaStoreId: Long): String? {
        val modifiedSec = modifiedSecById[mediaStoreId]
        val changes = changesById[mediaStoreId]
        return if (modifiedSec == null && changes == null) null else "${modifiedSec ?: 0}.${changes ?: 0}"
    }

    companion object {
        val inThisProcess = CoverVersions()
    }
}
