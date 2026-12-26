package dev.musicplayer.music_player.analysis

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import java.io.DataInputStream
import java.io.IOException
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * What a file says about its audio track before any of it is decoded; null when it does not say.
 * [isMp4]: the file is known to be an MP4 (M4A); only [MediaCodecReader.facts] looks.
 * [hiddenUs]: what the decoder leaves out at both ends, as the file says. Up to Android 15 [durationUs] counts it for an
 * M4A, on newer ones it does not.
 */
internal class TrackFacts(
    val mime: String,
    val durationUs: Long?,
    val sampleRate: Int?,
    val channels: Int?,
    val isMp4: Boolean = false,
    val hiddenUs: Long = 0,
)

/** One chunk from the platform decoder: its time and its interleaved samples, which are reused for the next chunk. */
internal class DecodedChunk(val timeUs: Long, val samples: FloatArray, val frames: Int, val channels: Int, val sampleRate: Int)

/** The phone gives no more than 16 bits of this song. It can still be read without asking for more. */
internal class OnlySixteenBitsException(message: String, cause: Throwable? = null) : AudioDecodeException(message, cause)

/** For a caller that wants more than 16 bits of a song: which decoders to ask for float, and how to tell when one lies. */
internal class FloatDecoders(
    /** The name of the phone's decoder for this MIME type whose float is real; null when it has none. */
    val nameFor: (mimeType: String) -> String?,
    /** Whether a buffer that is said to hold floats holds something else. */
    val isFalseFloat: (ByteBuffer) -> Boolean,
    /** Told the name of a decoder that lied. */
    val onFalseFloat: (decoderName: String) -> Unit,
    /** Opens the song's undecoded packets, for a phone whose reader decodes the song itself, to 16 bits. Null: no other way. */
    val openPackets: (() -> SoundPackets)? = null,
)

/**
 * Reads songs with the platform decoder (MediaExtractor + MediaCodec). Problems are [AudioDecodeException]s.
 * [setSource] opens the song; another one than the usual reads a file that is open already.
 */
internal class MediaCodecReader(
    private val context: Context,
    private val setSource: (MediaExtractor, Uri) -> Unit = { extractor, uri -> extractor.setDataSource(context, uri, null) },
) {

    fun facts(uri: Uri): TrackFacts = withTrack(uri) { _, format -> factsOf(format, isMp4(uri)) }

    /**
     * Decodes the song from the packet at or before [fromUs] and gives each chunk to [onChunk] until
     * the song ends or [onChunk] returns false. Throws when [isStopped]. [onFormat] gets the sample
     * rate once, before the first chunk. [givesUpWhenHung]: also throws when the decoder takes and gives nothing for a
     * long time, instead of waiting for ever. Returns the last sample rate.
     *
     * With [floatDecoders] every chunk has more than 16 bits, or an [OnlySixteenBitsException] comes out. That is before
     * the first chunk, but for a decoder that only says float: its silence can't be told from real silence. And but for
     * [FloatDecoders.openPackets]: whatever fails there, also later in the song, may still work with 16 bits.
     */
    fun read(
        uri: Uri,
        fromUs: Long = 0,
        onFormat: (Int, TrackFacts) -> Unit = { _, _ -> },
        isStopped: () -> Boolean = { false },
        givesUpWhenHung: Boolean = false,
        floatDecoders: FloatDecoders? = null,
        onChunk: (DecodedChunk) -> Boolean,
    ): Int = withTrack(uri) { extractor, format ->
        if (fromUs > 0) extractor.seekTo(fromUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
        val facts = factsOf(format)
        val openPackets = floatDecoders?.openPackets?.takeIf { fromUs == 0L && isDecodedTo16Bits(format) }
        if (openPackets == null) {
            decode(ReaderPackets(extractor, format), { onFormat(it, facts) }, isStopped, givesUpWhenHung, floatDecoders, onChunk)
        } else {
            orOnlySixteenBits(isStopped, onChunk) { onOwnChunk ->
                openPackets().use { decode(it, { rate -> onFormat(rate, facts) }, isStopped, givesUpWhenHung, floatDecoders, onOwnChunk) }
            }
        }
    }

    /** Some phones' readers decode a FLAC themselves, and most of them drop what is above 16 bits. */
    private fun isDecodedTo16Bits(format: MediaFormat) = format.getString(MediaFormat.KEY_MIME) == MediaFormat.MIMETYPE_AUDIO_RAW &&
        (!format.containsKey(MediaFormat.KEY_PCM_ENCODING) || format.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_16BIT)

    /** Every failure of [read] is an [OnlySixteenBitsException], but not one of [onChunk], and not the one of a stop. */
    private fun orOnlySixteenBits(isStopped: () -> Boolean, onChunk: (DecodedChunk) -> Boolean, read: ((DecodedChunk) -> Boolean) -> Int): Int {
        var isWithCaller = false
        try {
            return read { chunk ->
                isWithCaller = true
                onChunk(chunk).also { isWithCaller = false }
            }
        } catch (e: OnlySixteenBitsException) {
            throw e
        } catch (e: Exception) {
            throw if (isWithCaller || isStopped()) e else OnlySixteenBitsException("The song's own packets can't be decoded", e)
        }
    }

    private fun decode(
        packets: SoundPackets,
        onRate: (Int) -> Unit,
        isStopped: () -> Boolean,
        givesUpWhenHung: Boolean,
        floatDecoders: FloatDecoders?,
        onChunk: (DecodedChunk) -> Boolean,
    ): Int {
        val format = packets.format
        val mime = format.getString(MediaFormat.KEY_MIME)!!
        // Sound that the reader decoded itself needs no such decoder: its format says already how many bits come.
        val floatDecoder = floatDecoders?.takeIf { mime != MediaFormat.MIMETYPE_AUDIO_RAW }?.let {
            it.nameFor(mime) ?: throw OnlySixteenBitsException("No decoder for $mime gives float")
        }
        if (floatDecoder != null || AudioDecoder.asksForFloat(mime)) format.setInteger(MediaFormat.KEY_PCM_ENCODING, AudioFormat.ENCODING_PCM_FLOAT)
        val codec = if (floatDecoder == null) MediaCodec.createDecoderByType(mime) else floatDecoderCalled(floatDecoder)
        val checkBits = { buffer: ByteBuffer, encoding: Int ->
            if (floatDecoders != null) requireMoreThan16Bits(floatDecoders, floatDecoder, buffer, encoding)
        }
        try {
            try {
                codec.configure(format, null, null, 0)
                codec.start()
            } catch (e: Exception) {
                throw if (floatDecoder == null) e else OnlySixteenBitsException("$floatDecoder does not start with float", e)
            }
            return pump(packets, codec, onRate, isStopped, givesUpWhenHung, checkBits, onChunk)
        } finally {
            runCatching { codec.stop() }
            runCatching { codec.release() }
        }
    }

    private fun floatDecoderCalled(name: String): MediaCodec = try {
        MediaCodec.createByCodecName(name)
    } catch (e: Exception) {
        throw OnlySixteenBitsException("$name can't be opened", e)
    }

    /** [decoderName] is null when the phone's reader gives the samples itself. */
    private fun requireMoreThan16Bits(floatDecoders: FloatDecoders, decoderName: String?, buffer: ByteBuffer, encoding: Int) {
        if (encoding == AudioFormat.ENCODING_PCM_16BIT) throw OnlySixteenBitsException("${decoderName ?: "The reader"} gives 16 bits")
        if (encoding == AudioFormat.ENCODING_PCM_FLOAT && floatDecoders.isFalseFloat(buffer)) {
            decoderName?.let(floatDecoders.onFalseFloat)
            throw OnlySixteenBitsException("${decoderName ?: "The reader"} said float but gave something else")
        }
    }

    /** By the file's first bytes: Android names the same type for the AAC in an MP4 and in a raw .aac file. */
    private fun isMp4(uri: Uri): Boolean = try {
        context.contentResolver.openInputStream(uri)?.use(::startsAsMp4) ?: false
    } catch (e: IOException) {
        false // Not known: the song is read from start to end, which reports a file that can't be read.
    }

    private fun factsOf(format: MediaFormat, isMp4: Boolean = false) = TrackFacts(
        format.getString(MediaFormat.KEY_MIME)!!,
        if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) else null,
        if (format.containsKey(MediaFormat.KEY_SAMPLE_RATE)) format.getInteger(MediaFormat.KEY_SAMPLE_RATE) else null,
        if (format.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) format.getInteger(MediaFormat.KEY_CHANNEL_COUNT) else null,
        isMp4,
        hiddenUsOf(format),
    )

    private fun hiddenUsOf(format: MediaFormat): Long {
        fun framesOf(key: String) = if (format.containsKey(key)) format.getInteger(key).toLong() else 0L
        val frames = framesOf(MediaFormat.KEY_ENCODER_DELAY) + framesOf(MediaFormat.KEY_ENCODER_PADDING)
        // Counted at the track's own rate, which is half the decoder's for HE-AAC.
        return if (frames == 0L) 0 else frames * MICROS_PER_SECOND / format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
    }

    private fun <T> withTrack(uri: Uri, use: (MediaExtractor, MediaFormat) -> T): T {
        val extractor = MediaExtractor()
        try {
            setSource(extractor, uri)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith(AUDIO_MIME_PREFIX) == true
            } ?: throw AudioDecodeException("The file has no audio track")
            extractor.selectTrack(track)
            return use(extractor, extractor.getTrackFormat(track))
        } catch (e: AudioDecodeException) {
            throw e
        } catch (e: Exception) {
            throw AudioDecodeException("Could not decode the song: ${e.message}", e)
        } finally {
            extractor.release()
        }
    }

    private fun pump(
        packets: SoundPackets,
        codec: MediaCodec,
        onRate: (Int) -> Unit,
        isStopped: () -> Boolean,
        givesUpWhenHung: Boolean,
        checkBits: (ByteBuffer, encoding: Int) -> Unit,
        onChunk: (DecodedChunk) -> Boolean,
    ): Int {
        val inputFormat = packets.format
        val info = MediaCodec.BufferInfo()
        var output = AudioDecoder.OutputLayout.from(codec.outputFormat, inputFormat)
        var rateSent = false
        var inputDone = false
        val inputTimes = DecoderInputTimes()
        // Counted, not timed: a phone that sleeps or freezes the app between two waits must not look like a hung decoder.
        var idleWaits = 0
        while (true) {
            if (isStopped()) throw AudioDecodeException("Stopped")
            // Fill every free input buffer, then wait for decoded audio.
            while (!inputDone) {
                val inIndex = codec.dequeueInputBuffer(0)
                if (inIndex < 0) break
                idleWaits = 0
                val buffer = codec.getInputBuffer(inIndex)!!
                val size = packets.next(buffer)
                if (size < 0) {
                    codec.queueInputBuffer(inIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                    inputDone = true
                } else {
                    codec.queueInputBuffer(inIndex, 0, size, inputTimes.next(packets.timeUs), 0)
                }
            }
            val outIndex = codec.dequeueOutputBuffer(info, TIMEOUT_US)
            if (outIndex == MediaCodec.INFO_TRY_AGAIN_LATER) idleWaits++ else idleWaits = 0
            if (givesUpWhenHung && idleWaits >= MOST_IDLE_WAITS) throw AudioDecodeException("The decoder hangs")
            when {
                outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> output = AudioDecoder.OutputLayout.from(codec.outputFormat, inputFormat)
                outIndex >= 0 -> {
                    val buffer = if (info.size > 0) codec.getOutputBuffer(outIndex)!!.order(ByteOrder.nativeOrder()) else null
                    if (buffer != null) {
                        buffer.position(info.offset)
                        buffer.limit(info.offset + info.size)
                        checkBits(buffer, output.encoding)
                    }
                    if (!rateSent) {
                        onRate(output.sampleRate)
                        rateSent = true
                    }
                    var goesOn = true
                    if (buffer != null) {
                        val frames = info.size / (output.bytesPerSample * output.channels)
                        goesOn = onChunk(DecodedChunk(info.presentationTimeUs, output.read(buffer, frames), frames, output.channels, output.sampleRate))
                    }
                    codec.releaseOutputBuffer(outIndex, false)
                    if (!goesOn) return output.sampleRate
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) {
                        if (!rateSent) throw AudioDecodeException("The decoder gave no audio")
                        return output.sampleRate
                    }
                }
            }
        }
    }

    companion object {
        private const val AUDIO_MIME_PREFIX = "audio/"
        private const val MICROS_PER_SECOND = 1_000_000L

        /** An MP4 begins with the box "ftyp": four bytes of length, then the name. */
        private const val MP4_FIRST_BOX = "ftyp"
        private const val MP4_BOX_NAME_AT = 4

        /** How long to wait for decoded audio; input buffers are only polled. */
        private const val TIMEOUT_US = 10_000L

        /** Of [TIMEOUT_US], so 10 s in a row; a busy phone needs milliseconds. */
        private const val MOST_IDLE_WAITS = 1_000

        /** Throws an [IOException] when the file is shorter than that. */
        fun startsAsMp4(file: InputStream): Boolean {
            val head = ByteArray(MP4_BOX_NAME_AT + MP4_FIRST_BOX.length)
            DataInputStream(file).readFully(head)
            return String(head, MP4_BOX_NAME_AT, MP4_FIRST_BOX.length, Charsets.ISO_8859_1) == MP4_FIRST_BOX
        }
    }
}
