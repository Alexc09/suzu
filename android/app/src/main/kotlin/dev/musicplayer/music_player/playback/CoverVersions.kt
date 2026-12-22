package dev.musicplayer.music_player.playback

import java.util.concurrent.ConcurrentHashMap

/**
 * The version of each song's cover, for the addresses under which the notification, the lock
 * screen, the widgets and the car load it. They keep a picture for as long as its address stays the
 * same, so a song whose file changed needs a new one, and only such a song.
 *
 * The version is when the file last changed, as the app's last scan read it, and how often its tags
 * were saved since this process started: a save shows at once, before the next scan.
 */
class CoverVersions {
    private val modifiedSecById = ConcurrentHashMap<Long, Long>()
    private val savesById = ConcurrentHashMap<Long, Int>()

    fun remember(mediaStoreId: Long, modifiedSec: Long) {
        modifiedSecById[mediaStoreId] = modifiedSec
    }

    /** The song's tags or cover were written, and MediaStore has read the file again. */
    fun onTagsSaved(mediaStoreId: Long) {
        savesById.merge(mediaStoreId, 1, Int::plus)
    }

    /** Null while nothing is known of the file. */
    fun of(mediaStoreId: Long): String? {
        val modifiedSec = modifiedSecById[mediaStoreId]
        val saves = savesById[mediaStoreId]
        return if (modifiedSec == null && saves == null) null else "${modifiedSec ?: 0}.${saves ?: 0}"
    }

    companion object {
        val inThisProcess = CoverVersions()
    }
}
