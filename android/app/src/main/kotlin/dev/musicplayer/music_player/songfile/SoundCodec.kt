package dev.musicplayer.music_player.songfile

import java.nio.ByteBuffer

/**
 * An encoder that is fed and emptied in turns. Its problems are [SongEncodeException]s. The samples go in
 * interleaved and in the phone's byte order: 16-bit whole numbers, or for a FLAC with 24 bits floats.
 */
interface SoundCodec : AutoCloseable {
    enum class Output { NOTHING_YET, SOME, END }

    /** A free buffer for the next samples, or null when none came free in [waitUs]. [queue] must follow. */
    fun freeInput(waitUs: Long): ByteBuffer?

    /** Sends the first [bytes] bytes of the buffer of [freeInput]. With [isEnd] nothing may follow. */
    fun queue(bytes: Int, timeUs: Long, isEnd: Boolean)

    /**
     * Gives the next encoded bytes to [onBytes], if any come in [waitUs]: with isHeader the file's start (it can come
     * more than once), else one packet, or one FLAC frame. The buffer is only good during the call.
     */
    fun takeOutput(waitUs: Long, onBytes: (bytes: ByteBuffer, isHeader: Boolean) -> Unit): Output
}
