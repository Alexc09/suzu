package dev.musicplayer.music_player.trim

/**
 * What tells one state of a song's file from another without reading it all: its size and the
 * time it was last written (to the nanosecond where Android gives it). A file written again gets
 * a new stamp, so nothing read from its old bytes is used for it.
 */
data class SongFileStamp(val mediaStoreId: Long, val sizeBytes: Long, val modifiedNs: Long)

/**
 * The waveforms of the last few songs read, by [SongFileStamp], so opening Trim song again on a
 * song shows it at once, and the save check knows the song's decoded length. A song's older
 * stamps go when a newer one comes in. Safe to use from several threads.
 */
class WaveformCache(private val maxSongs: Int) {
    private val waveforms = LinkedHashMap<SongFileStamp, Waveform>(maxSongs + 1, LOAD_FACTOR, true)

    @Synchronized
    fun get(stamp: SongFileStamp): Waveform? = waveforms[stamp]

    @Synchronized
    fun put(stamp: SongFileStamp, waveform: Waveform) {
        waveforms.keys.removeAll { it.mediaStoreId == stamp.mediaStoreId }
        waveforms[stamp] = waveform
        while (waveforms.size > maxSongs) waveforms.remove(waveforms.keys.first())
    }

    private companion object {
        const val LOAD_FACTOR = 0.75f
    }
}
