package dev.musicplayer.music_player.songfile

/**
 * How far a save is, in whole percent from 0 to 100, each number once and never a smaller one. Null, once: the song
 * does not say how long it is, so there is no number until its sound is written.
 */
class SongFileProgress(private val onProgress: (Int?) -> Unit) {
    private var songFrames: Long? = null
    private var framesRead = 0L
    private var last = -1
    private var hasSaidUnknown = false

    /** [frames] is what the song's file declares; it may be wrong. Again when the song is read anew from its start. */
    fun startSong(frames: Long?) {
        songFrames = frames?.takeIf { it > 0 }
        framesRead = 0
        if (songFrames != null) {
            report(0)
        } else if (!hasSaidUnknown) {
            hasSaidUnknown = true
            onProgress(null)
        }
    }

    fun addSongFrames(frames: Int) {
        framesRead += frames
        songFrames?.let { report((framesRead * SOUND_WRITTEN / it).coerceAtMost(SOUND_WRITTEN.toLong()).toInt()) }
    }

    fun soundWritten() = report(SOUND_WRITTEN)

    fun tagsWritten() = report(TAGS_WRITTEN)

    fun copied(bytes: Long, ofBytes: Long) {
        if (ofBytes > 0) report(TAGS_WRITTEN + (bytes * (COPIED - TAGS_WRITTEN) / ofBytes).toInt().coerceAtMost(COPIED - TAGS_WRITTEN))
    }

    fun saved() = report(SAVED)

    private fun report(percent: Int) {
        if (percent <= last) return
        last = percent
        onProgress(percent)
    }

    private companion object {
        const val SOUND_WRITTEN = 95
        const val TAGS_WRITTEN = 97
        const val COPIED = 99
        const val SAVED = 100
    }
}
