package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.nio.ByteBuffer

/**
 * Feeds a [codec] and empties it in turns, and fails when it hangs. After any failure the codec is closed. The buffers of
 * [onHeader] (it can come more than once) and [onPacket] are only good during the call.
 */
internal class EncoderLoop(
    /** Of the encoder, for messages. */
    private val name: String,
    codec: SoundCodec,
    private val sampleRateHz: Int,
    private val channels: Int,
    private val bits: SampleBits,
    private val mostFramesPerInput: Int,
    private val nanoTime: () -> Long,
    private val onHeader: (ByteBuffer) -> Unit,
    private val onPacket: (ByteBuffer) -> Unit,
) : AutoCloseable {
    private val dither = Dither(bits)
    private val rounded = IntArray(mostFramesPerInput * channels)
    private var openCodec: SoundCodec? = codec
    private var hasEnded = false

    /** How long the encoder has done nothing, and when that was last looked at. */
    private var idleNs = 0L
    private var lastLookNs = 0L

    var framesIn = 0L
        private set

    fun write(samples: FloatArray, frames: Int) {
        requireWholePiece(samples, frames, channels)
        closeOnFailure { codec ->
            val bytesPerFrame = channels * bytesPerInputSample
            var done = 0
            while (done < frames) {
                val input = waitForInput(codec)
                val count = minOf(frames - done, mostFramesPerInput, input.remaining() / bytesPerFrame)
                if (count == 0) throw failed("The $name encoder's buffer is too small")
                dither.round(samples, done * channels, count * channels, rounded)
                for (i in 0 until count * channels) put(input, rounded[i])
                codec.queue(count * bytesPerFrame, timeUs(), isEnd = false)
                framesIn += count
                done += count
            }
        }
    }

    /** Tells the encoder that nothing follows, and takes all that it still has. */
    fun end() = closeOnFailure { codec ->
        waitForInput(codec)
        codec.queue(0, timeUs(), isEnd = true)
        hasMoved()
        while (!hasEnded) {
            take(codec, OUTPUT_WAIT_US)
            failWhenHung()
        }
    }

    override fun close() {
        openCodec?.close()
        openCodec = null
    }

    /** For the steps of the caller that must free the encoder too when they fail. */
    inline fun closeOnFailure(work: (SoundCodec) -> Unit) {
        val codec = checkNotNull(openCodec) { "The $name file is closed" }
        try {
            work(codec)
        } catch (e: Throwable) {
            close()
            throw e
        }
    }

    private val bytesPerInputSample get() = if (bits == SampleBits.SIXTEEN) Short.SIZE_BYTES else Float.SIZE_BYTES

    /** A float holds every 24-bit number exactly, so the encoder gets back just what was rounded here. */
    private fun put(input: ByteBuffer, sample: Int) {
        if (bits == SampleBits.SIXTEEN) input.putShort(sample.toShort()) else input.putFloat(sample.toFloat() / bits.fullScale)
    }

    private fun timeUs() = framesIn * MICROS_PER_SECOND / sampleRateHz

    /**
     * Empties the encoder before each piece: with no room for its output it takes no input (and the FLAC one of Android 8
     * to 10 stops the phone's media service when it has only one free place at the start).
     */
    private fun waitForInput(codec: SoundCodec): ByteBuffer {
        hasMoved()
        while (true) {
            while (take(codec, waitUs = 0) != SoundCodec.Output.NOTHING_YET) {
                if (hasEnded) throw failed("The $name encoder ended before the song")
                failWhenHung()
            }
            codec.freeInput(INPUT_WAIT_US)?.let { return it }
            failWhenHung()
        }
    }

    private fun take(codec: SoundCodec, waitUs: Long): SoundCodec.Output {
        val output = codec.takeOutput(waitUs) { bytes, isHeader ->
            if (isHeader) {
                onHeader(bytes)
            } else {
                onPacket(bytes)
                hasMoved()
            }
        }
        if (output == SoundCodec.Output.END) hasEnded = true
        return output
    }

    /** The encoder took or gave something. */
    private fun hasMoved() {
        idleNs = 0
        lastLookNs = nanoTime()
    }

    /** The clock goes on while Android sleeps or freezes the app between two looks: that is not an encoder that hangs. */
    private fun failWhenHung() {
        val now = nanoTime()
        idleNs += minOf(now - lastLookNs, MOST_BETWEEN_LOOKS_NS)
        lastLookNs = now
        if (idleNs > MOST_WAIT_NS) throw failed("The $name encoder did nothing for ${MOST_WAIT_NS / 1_000_000_000} s")
    }

    private fun failed(message: String) = SongEncodeException(Reason.ENCODER_FAILED, message)

    private companion object {
        const val MICROS_PER_SECOND = 1_000_000L

        /** Short: while it waits for input, finished output is not fetched. */
        const val INPUT_WAIT_US = 2_000L
        const val OUTPUT_WAIT_US = 10_000L

        /** An encoder that does nothing for so long hangs; a busy phone needs milliseconds. */
        const val MOST_WAIT_NS = 10_000_000_000L

        /** Each wait takes milliseconds, so more than this between two looks is the app's own standstill. */
        const val MOST_BETWEEN_LOOKS_NS = 1_000_000_000L
    }
}
