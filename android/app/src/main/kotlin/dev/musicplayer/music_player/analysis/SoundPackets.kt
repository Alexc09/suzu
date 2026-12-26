package dev.musicplayer.music_player.analysis

import android.media.MediaExtractor
import android.media.MediaFormat
import java.nio.ByteBuffer

/** A song's sound as it stands in the file, packet by packet, for a platform decoder. */
internal interface SoundPackets : AutoCloseable {
    /** For the decoder. */
    val format: MediaFormat

    /** The time of the packet that [next] gave last. */
    val timeUs: Long

    /** Writes the next packet to the start of [buffer]. Returns its bytes, or a negative number at the song's end. */
    fun next(buffer: ByteBuffer): Int
}

/** The packets of Android's own reader, from where it stands. It is not closed here. */
internal class ReaderPackets(private val reader: MediaExtractor, override val format: MediaFormat) : SoundPackets {
    override var timeUs = 0L
        private set

    override fun next(buffer: ByteBuffer): Int {
        val size = reader.readSampleData(buffer, 0)
        if (size >= 0) {
            timeUs = reader.sampleTime
            reader.advance()
        }
        return size
    }

    override fun close() = Unit
}
