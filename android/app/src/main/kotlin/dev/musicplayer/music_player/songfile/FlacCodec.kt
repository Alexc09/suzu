package dev.musicplayer.music_player.songfile

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaFormat
import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * A FLAC encoder that is fed and emptied in turns. Its problems are [SongEncodeException]s. The samples go in
 * interleaved and in the phone's byte order: 16-bit whole numbers, or for 24 bits floats.
 */
interface FlacCodec : AutoCloseable {
    enum class Output { NOTHING_YET, SOME, END }

    /** A free buffer for the next samples, or null when none came free in [waitUs]. [queue] must follow. */
    fun freeInput(waitUs: Long): ByteBuffer?

    /** Sends the first [bytes] bytes of the buffer of [freeInput]. With [isEnd] nothing may follow. */
    fun queue(bytes: Int, timeUs: Long, isEnd: Boolean)

    /**
     * Gives the next encoded bytes to [onBytes], if any come in [waitUs]: with isHeader the file's start (it can come
     * more than once), else one FLAC frame. The buffer is only good during the call.
     */
    fun takeOutput(waitUs: Long, onBytes: (bytes: ByteBuffer, isHeader: Boolean) -> Unit): Output
}

/** Android's own encoder. */
internal class AndroidFlacCodec private constructor(private val codec: MediaCodec) : FlacCodec {
    private val info = MediaCodec.BufferInfo()
    private var inputIndex = NONE

    override fun freeInput(waitUs: Long): ByteBuffer? = asEncodeFailure {
        inputIndex = codec.dequeueInputBuffer(waitUs)
        if (inputIndex < 0) null else codec.getInputBuffer(inputIndex)?.apply { clear() }?.order(ByteOrder.nativeOrder())
    }

    override fun queue(bytes: Int, timeUs: Long, isEnd: Boolean) = asEncodeFailure {
        codec.queueInputBuffer(inputIndex, 0, bytes, timeUs, if (isEnd) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0)
    }

    override fun takeOutput(waitUs: Long, onBytes: (ByteBuffer, Boolean) -> Unit): FlacCodec.Output {
        val index = asEncodeFailure { codec.dequeueOutputBuffer(info, waitUs) }
        if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
            asEncodeFailure { codec.outputFormat.getByteBuffer(HEADER_KEY) }?.let { onBytes(it.duplicate(), true) }
            return FlacCodec.Output.SOME
        }
        if (index < 0) return FlacCodec.Output.NOTHING_YET
        if (info.size > 0) {
            val bytes = asEncodeFailure { codec.getOutputBuffer(index) }
                ?: throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder gave no buffer")
            bytes.limit(info.offset + info.size).position(info.offset)
            // Not in asEncodeFailure: a full disk is not the encoder's failure.
            onBytes(bytes, info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0)
        }
        asEncodeFailure { codec.releaseOutputBuffer(index, false) }
        return if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) FlacCodec.Output.END else FlacCodec.Output.SOME
    }

    override fun close() {
        // Best effort: an encoder that failed can't be stopped, and release frees it all the same.
        runCatching { codec.stop() }
        codec.release()
    }

    companion object {
        private const val NONE = -1

        /** MediaFormat's name for what stands before the first frame. */
        private const val HEADER_KEY = "csd-0"

        fun open(sampleRateHz: Int, channels: Int, bits: SampleBits): FlacCodec {
            val codec = try {
                MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_FLAC)
            } catch (e: IOException) {
                throw SongEncodeException(Reason.NO_ENCODER, "This phone has no FLAC encoder", e)
            } catch (e: IllegalArgumentException) {
                throw SongEncodeException(Reason.NO_ENCODER, "This phone has no FLAC encoder", e)
            }
            try {
                start(codec, sampleRateHz, channels, bits)
            } catch (e: Exception) {
                codec.release()
                throw e
            }
            return AndroidFlacCodec(codec)
        }

        /** Another type of encoder that takes 16-bit samples. [name] is for messages. */
        fun openEncoder(format: MediaFormat, name: String): FlacCodec {
            val codec = try {
                MediaCodec.createEncoderByType(checkNotNull(format.getString(MediaFormat.KEY_MIME)))
            } catch (e: IOException) {
                throw SongEncodeException(Reason.NO_ENCODER, "This phone has no $name encoder", e)
            } catch (e: IllegalArgumentException) {
                throw SongEncodeException(Reason.NO_ENCODER, "This phone has no $name encoder", e)
            }
            try {
                codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
                codec.start()
            } catch (e: Exception) {
                codec.release()
                if (e !is IllegalArgumentException && e !is IllegalStateException) throw e
                throw SongEncodeException(Reason.FORMAT_NOT_TAKEN, "The $name encoder does not take $format", e)
            }
            return AndroidFlacCodec(codec)
        }

        private fun start(codec: MediaCodec, sampleRateHz: Int, channels: Int, bits: SampleBits) {
            val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_FLAC, sampleRateHz, channels)
            val encoding = if (bits == SampleBits.SIXTEEN) AudioFormat.ENCODING_PCM_16BIT else AudioFormat.ENCODING_PCM_FLOAT
            format.setInteger(MediaFormat.KEY_PCM_ENCODING, encoding)
            val what = "FLAC with $sampleRateHz Hz, $channels channels and ${bits.count} bits"
            try {
                codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            } catch (e: IllegalArgumentException) {
                throw SongEncodeException(Reason.FORMAT_NOT_TAKEN, "The encoder takes no $what", e)
            } catch (e: IllegalStateException) {
                throw SongEncodeException(Reason.FORMAT_NOT_TAKEN, "The encoder takes no $what", e)
            }
            // An encoder without float ignores the wish and would read the floats as 16-bit samples: noise.
            val taken = asEncodeFailure { codec.inputFormat }
            val takenEncoding =
                if (taken.containsKey(MediaFormat.KEY_PCM_ENCODING)) taken.getInteger(MediaFormat.KEY_PCM_ENCODING) else AudioFormat.ENCODING_PCM_16BIT
            if (takenEncoding != encoding) throw SongEncodeException(Reason.FORMAT_NOT_TAKEN, "The encoder takes no $what")
            asEncodeFailure { codec.start() }
        }

        /** MediaCodec reports its own errors, and calls after them, as [IllegalStateException]s. */
        private inline fun <T> asEncodeFailure(call: () -> T): T = try {
            call()
        } catch (e: IllegalStateException) {
            throw SongEncodeException(Reason.ENCODER_FAILED, "The FLAC encoder failed: ${e.message}", e)
        }
    }
}
