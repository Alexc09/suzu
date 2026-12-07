package dev.musicplayer.music_player.songwrite

/** Who else may be reading a song's file while it is written over (the player). */
interface SongFileUsers {
    /** Runs [write] while nobody reads the song's file, and lets them go on after it, also when it fails. */
    fun <T> whileOff(mediaStoreId: Long, write: () -> T): T

    /** Nobody, or the caller took care of it (Trim song: the app moves the player on first). */
    object None : SongFileUsers {
        override fun <T> whileOff(mediaStoreId: Long, write: () -> T): T = write()
    }
}
