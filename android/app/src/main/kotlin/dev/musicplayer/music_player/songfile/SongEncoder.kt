package dev.musicplayer.music_player.songfile

import java.io.IOException
import java.nio.ByteBuffer
import java.nio.channels.FileChannel

/**
 * Writes sound into a new file: [write] each piece, then [finish], and always [close]. Without [finish], or after
 * any failure, the file is a half one, and the caller deletes it. The caller also closes the file.
 */
interface SongEncoder : AutoCloseable {
    /** Adds the first [frames] frames (at least one) of [samples]: interleaved, full scale is 1.0. */
    fun write(samples: FloatArray, frames: Int)

    /** Writes the end, and what the file's start says about its length. */
    fun finish()

    /** Frees the encoder. Can be called more than once. */
    override fun close()
}

/** The file could not be encoded (not a problem of the disk, which gives other [IOException]s). */
class SongEncodeException(val reason: Reason, message: String, cause: Throwable? = null) : IOException(message, cause) {
    enum class Reason {
        /** The kind of file can't be that big. */
        TOO_BIG,

        /** The phone has no such encoder. */
        NO_ENCODER,

        /** The encoder does not take this sample rate, number of channels or [SampleBits]. */
        FORMAT_NOT_TAKEN,

        /** The encoder stopped, hung or gave something wrong. */
        ENCODER_FAILED,
    }
}

/**
 * The end of a [SongFilePipeline]: opens the encoder once the pipeline knows the new file's rate and channels, and
 * counts what goes in.
 */
class SongEncoderSink(private val open: (sampleRateHz: Int, channels: Int) -> SongEncoder) : SongSoundSink, AutoCloseable {
    private var encoder: SongEncoder? = null
    private var frames = 0L

    override fun start(sampleRateHz: Int, channels: Int) {
        check(encoder == null) { "The new file was started twice" }
        encoder = open(sampleRateHz, channels)
    }

    override fun write(samples: FloatArray, frames: Int) {
        started().write(samples, frames)
        this.frames += frames
    }

    /** Makes the file whole and returns its frames. Without it, the file is a half one that the caller deletes. */
    fun finish(): Long {
        started().finish()
        return frames
    }

    override fun close() {
        encoder?.close()
    }

    private fun started() = checkNotNull(encoder) { "The new file was not started" }
}

internal fun requireWholePiece(samples: FloatArray, frames: Int, channels: Int) =
    require(frames > 0 && frames.toLong() * channels <= samples.size) { "$frames frames in ${samples.size} samples" }

/** Writes all of [bytes] at the file's position. */
internal fun FileChannel.append(bytes: ByteBuffer) {
    while (bytes.hasRemaining()) write(bytes)
}

/** Writes all of [bytes] at [position]; the file's own position stays. */
internal fun FileChannel.overwrite(bytes: ByteBuffer, position: Long) {
    var at = position
    while (bytes.hasRemaining()) at += write(bytes, at)
}
