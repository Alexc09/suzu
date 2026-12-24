package dev.musicplayer.music_player.songfile

import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/** The MP3 could not be encoded (not a problem of the file, which gives other [IOException]s). */
class Mp3EncodeException(message: String) : IOException(message)

/**
 * Writes sound as an MP3 of 320 kbps into [file], from the file's position on: [write] each piece, then
 * [finish], and always [close]. An MP3 starts with a frame that holds the length and the silence the
 * encoder added; it is known only at the end, so [finish] goes back to write it. [file] must therefore be
 * one that can be written at any place (not opened for appending), and nobody else may move its position
 * before [finish]. The caller closes [file].
 *
 * Any failure frees the encoder and leaves an unfinished MP3 in the file. The calls may come from
 * different threads: [close] waits for a [write] that is running.
 *
 * Throws [Mp3EncodeException] for a sample rate other than 32, 44.1 or 48 kHz, or not 1 or 2 channels.
 */
internal class Mp3Encoder(
    private val file: FileChannel,
    sampleRate: Int,
    private val channels: Int,
    private val library: Mp3EncoderLibrary = NativeMp3Encoder,
) : AutoCloseable {
    private val start = file.position()
    private val bytes = ByteArray(Mp3EncoderLibrary.OUT_BYTES)
    private val buffer = ByteBuffer.wrap(bytes)
    private var handle = 0L

    init {
        if (!library.isLoaded) throw Mp3EncodeException("The MP3 encoder is not in this app")
        handle = library.open(sampleRate, channels)
        if (handle == 0L) throw Mp3EncodeException("No MP3 with $sampleRate Hz and $channels channels")
    }

    /** Adds the first [frames] frames of [samples] (interleaved, full scale is 1.0). */
    @Synchronized
    fun write(samples: FloatArray, frames: Int) {
        check(handle != 0L) { "The MP3 is closed" }
        require(frames > 0 && frames.toLong() * channels <= samples.size) { "$frames frames in ${samples.size} samples" }
        closeOnFailure {
            var done = 0
            while (done < frames) {
                val count = minOf(frames - done, Mp3EncoderLibrary.MAX_WRITE_FRAMES)
                append(library.write(handle, samples, done, count, bytes))
                done += count
            }
        }
    }

    /** Writes the end and the first frame, and closes. The file's position is then behind the MP3. */
    @Synchronized
    fun finish() {
        check(handle != 0L) { "The MP3 is closed" }
        closeOnFailure {
            append(library.finish(handle, bytes))
            fill(library.infoFrame(handle, bytes))
            var position = start
            while (buffer.hasRemaining()) position += file.write(buffer, position)
        }
        close()
    }

    /** Frees the encoder. Without [finish] before it, the MP3 in the file is not complete. */
    @Synchronized
    override fun close() {
        if (handle != 0L) library.close(handle)
        handle = 0L
    }

    private fun append(count: Int) {
        fill(count)
        while (buffer.hasRemaining()) file.write(buffer)
    }

    /** Makes [buffer] hold the [count] bytes the library gave. */
    private fun fill(count: Int) {
        if (count < 0) throw Mp3EncodeException("The MP3 encoder failed ($count)")
        buffer.clear().limit(count)
    }

    private inline fun closeOnFailure(work: () -> Unit) {
        try {
            work()
        } catch (e: Throwable) {
            close()
            throw e
        }
    }
}
