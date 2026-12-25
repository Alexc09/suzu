package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.nio.ByteBuffer

/**
 * Writes sound with an encoder that packs a fixed time of it into each packet (AAC, Opus). Players hear as many frames
 * as went in: the [PacketFile] tells them what to leave out at both ends. An encoder that gives back less sound than
 * it got gives a [SongEncodeException]. Use it on one thread.
 */
internal class PacketEncoder(
    /** Of the encoder, for messages. */
    private val name: String,
    sampleRateHz: Int,
    private val channels: Int,
    private val file: PacketFile,
    nanoTime: () -> Long = System::nanoTime,
    openCodec: () -> SoundCodec,
) : SongEncoder {
    private var silenceInFront: Int? = null
    private var framesOut = 0L

    /** Known once the whole song went in. */
    private var songFrames: Long? = null
    private val loop =
        EncoderLoop(name, openCodec(), sampleRateHz, channels, SampleBits.SIXTEEN, MOST_FRAMES_PER_INPUT, nanoTime, ::start, ::add)

    override fun write(samples: FloatArray, frames: Int) = loop.write(samples, frames)

    override fun finish() {
        loop.closeOnFailure {
            val song = loop.framesIn
            if (song == 0L) throw failed("There is no sound to finish")
            songFrames = song
            // Pushes the song's last sound out, also of an encoder that keeps back as much as it put in front.
            loop.write(FloatArray(END_SILENCE_FRAMES * channels), END_SILENCE_FRAMES)
            loop.end()
            val heard = framesOut - knownSilence()
            if (heard < song) throw failed("The $name encoder gave $heard of $song frames")
            file.finish(song)
        }
        close()
    }

    override fun close() = loop.close()

    private fun start(header: ByteBuffer) {
        if (silenceInFront != null) return
        silenceInFront = file.start(ByteArray(header.remaining()).also { header.duplicate().get(it) })
    }

    private fun add(packet: ByteBuffer) {
        val startFrame = framesOut - knownSilence()
        framesOut += file.framesOf(packet)
        val end = songFrames
        // A packet that starts after the song holds only the silence that was put behind it.
        if (end == null || startFrame < end) file.add(packet, startFrame)
    }

    private fun knownSilence() = silenceInFront ?: throw failed("The $name encoder gave no header")

    private fun failed(message: String) = SongEncodeException(Reason.ENCODER_FAILED, message)

    private companion object {
        /** More than any encoder puts in front, and a packet. */
        const val END_SILENCE_FRAMES = 8_192
        const val MOST_FRAMES_PER_INPUT = 1_024
    }
}
