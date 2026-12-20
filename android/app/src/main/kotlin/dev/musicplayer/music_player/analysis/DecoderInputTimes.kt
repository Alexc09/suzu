package dev.musicplayer.music_player.analysis

/**
 * The time to give a platform decoder with each packet, from Android's media reader.
 *
 * Android's Opus decoder starts dropping the pre-skip (the first samples, which are not to be
 * played) again at every packet with time 0, and the media reader gives time 0 to every packet
 * inside the pre-skip. With a pre-skip longer than one packet, as in a song whose start was cut
 * off, the song would lose that much of its start. So only the first packet may have time 0.
 */
internal class DecoderInputTimes {
    private var isFirst = true

    fun next(readerTimeUs: Long): Long {
        val timeUs = if (isFirst) readerTimeUs else readerTimeUs.coerceAtLeast(1)
        isFirst = false
        return timeUs
    }
}
