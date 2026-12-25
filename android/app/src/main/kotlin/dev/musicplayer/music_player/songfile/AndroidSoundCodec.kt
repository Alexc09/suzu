package dev.musicplayer.music_player.songfile

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaFormat
import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** One of the phone's encoders. */
internal class AndroidSoundCodec private constructor(private val codec: MediaCodec, private val name: String) : SoundCodec {
    private val info = MediaCodec.BufferInfo()
    private var inputIndex = NONE

    override fun freeInput(waitUs: Long): ByteBuffer? = asEncodeFailure(name) {
        inputIndex = codec.dequeueInputBuffer(waitUs)
        if (inputIndex < 0) null else codec.getInputBuffer(inputIndex)?.apply { clear() }?.order(ByteOrder.nativeOrder())
    }

    override fun queue(bytes: Int, timeUs: Long, isEnd: Boolean) = asEncodeFailure(name) {
        codec.queueInputBuffer(inputIndex, 0, bytes, timeUs, if (isEnd) MediaCodec.BUFFER_FLAG_END_OF_STREAM else 0)
    }

    override fun takeOutput(waitUs: Long, onBytes: (ByteBuffer, Boolean) -> Unit): SoundCodec.Output {
        val index = asEncodeFailure(name) { codec.dequeueOutputBuffer(info, waitUs) }
        if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
            asEncodeFailure(name) { codec.outputFormat.getByteBuffer(HEADER_KEY) }?.let { onBytes(it.duplicate(), true) }
            return SoundCodec.Output.SOME
        }
        if (index < 0) return SoundCodec.Output.NOTHING_YET
        if (info.size > 0) {
            val bytes = asEncodeFailure(name) { codec.getOutputBuffer(index) }
                ?: throw SongEncodeException(Reason.ENCODER_FAILED, "The $name encoder gave no buffer")
            bytes.limit(info.offset + info.size).position(info.offset)
            // Not in asEncodeFailure: a full disk is not the encoder's failure.
            onBytes(bytes, info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0)
        }
        asEncodeFailure(name) { codec.releaseOutputBuffer(index, false) }
        return if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) SoundCodec.Output.END else SoundCodec.Output.SOME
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

        fun openFlac(sampleRateHz: Int, channels: Int, bits: SampleBits): SoundCodec {
            val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_FLAC, sampleRateHz, channels)
            val encoding = if (bits == SampleBits.SIXTEEN) AudioFormat.ENCODING_PCM_16BIT else AudioFormat.ENCODING_PCM_FLOAT
            format.setInteger(MediaFormat.KEY_PCM_ENCODING, encoding)
            return open(format, codecName = null, name = "FLAC") { taken ->
                // An encoder without float ignores the wish and would read the floats as 16-bit samples: noise.
                val takenEncoding =
                    if (taken.containsKey(MediaFormat.KEY_PCM_ENCODING)) taken.getInteger(MediaFormat.KEY_PCM_ENCODING) else AudioFormat.ENCODING_PCM_16BIT
                takenEncoding == encoding
            }
        }

        /**
         * The encoder called [codecName], as [AndroidPhoneCodecs.encoderFor] found it for [format]. Without a name the
         * phone's first one for the MIME type, which may not take this format.
         */
        fun open(format: MediaFormat, codecName: String? = null): SoundCodec =
            open(format, codecName, checkNotNull(format.getString(MediaFormat.KEY_MIME)))

        /** [name] is for messages; [isRight] looks at the input that the encoder takes. */
        private fun open(
            format: MediaFormat,
            codecName: String?,
            name: String,
            isRight: (taken: MediaFormat) -> Boolean = { true },
        ): SoundCodec {
            val codec = try {
                if (codecName != null) {
                    MediaCodec.createByCodecName(codecName)
                } else {
                    MediaCodec.createEncoderByType(checkNotNull(format.getString(MediaFormat.KEY_MIME)))
                }
            } catch (e: IOException) {
                throw SongEncodeException(Reason.NO_ENCODER, "This phone has no $name encoder", e)
            } catch (e: IllegalArgumentException) {
                throw SongEncodeException(Reason.NO_ENCODER, "This phone has no $name encoder", e)
            }
            try {
                configure(codec, format, name)
                if (!isRight(asEncodeFailure(name) { codec.inputFormat })) throw notTaken(format, name)
                asEncodeFailure(name) { codec.start() }
            } catch (e: Exception) {
                codec.release()
                throw e
            }
            return AndroidSoundCodec(codec, name)
        }

        private fun configure(codec: MediaCodec, format: MediaFormat, name: String) = try {
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        } catch (e: IllegalArgumentException) {
            throw notTaken(format, name, e)
        } catch (e: IllegalStateException) {
            throw notTaken(format, name, e)
        }

        private fun notTaken(format: MediaFormat, name: String, cause: Exception? = null) =
            SongEncodeException(Reason.FORMAT_NOT_TAKEN, "The $name encoder does not take $format", cause)

        /** MediaCodec reports its own errors, and calls after them, as [IllegalStateException]s. */
        private inline fun <T> asEncodeFailure(name: String, call: () -> T): T = try {
            call()
        } catch (e: IllegalStateException) {
            throw SongEncodeException(Reason.ENCODER_FAILED, "The $name encoder failed: ${e.message}", e)
        }
    }
}
