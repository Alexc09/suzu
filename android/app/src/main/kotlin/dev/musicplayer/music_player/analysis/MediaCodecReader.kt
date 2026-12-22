package dev.musicplayer.music_player.analysis

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import java.nio.ByteOrder

/** What a file says about its audio track before any of it is decoded; null when it does not say. */
internal class TrackFacts(val mime: String, val durationUs: Long?, val sampleRate: Int?, val channels: Int?)

/** One chunk from the platform decoder: its time and its interleaved samples, which are reused for the next chunk. */
internal class DecodedChunk(val timeUs: Long, val samples: FloatArray, val frames: Int, val channels: Int, val sampleRate: Int)

/** Reads songs with the platform decoder (MediaExtractor + MediaCodec). Problems are [AudioDecodeException]s. */
internal class MediaCodecReader(private val context: Context) {

    fun facts(uri: Uri): TrackFacts = withTrack(uri) { _, format -> factsOf(format) }

    /**
     * Decodes the song from the packet at or before [fromUs] and gives each chunk to [onChunk] until
     * the song ends or [onChunk] returns false. Throws when [isStopped]. [onFormat] gets the sample
     * rate once, before the first chunk. Returns the last sample rate.
     */
    fun read(
        uri: Uri,
        fromUs: Long = 0,
        onFormat: (Int, TrackFacts) -> Unit = { _, _ -> },
        isStopped: () -> Boolean = { false },
        onChunk: (DecodedChunk) -> Boolean,
    ): Int = withTrack(uri) { extractor, format ->
        if (fromUs > 0) extractor.seekTo(fromUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
        val facts = factsOf(format)
        if (AudioDecoder.asksForFloat(facts.mime)) format.setInteger(MediaFormat.KEY_PCM_ENCODING, AudioFormat.ENCODING_PCM_FLOAT)
        val codec = MediaCodec.createDecoderByType(facts.mime)
        try {
            codec.configure(format, null, null, 0)
            codec.start()
            pump(extractor, codec, format, { onFormat(it, facts) }, isStopped, onChunk)
        } finally {
            runCatching { codec.stop() }
            runCatching { codec.release() }
        }
    }

    private fun factsOf(format: MediaFormat) = TrackFacts(
        format.getString(MediaFormat.KEY_MIME)!!,
        if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) else null,
        if (format.containsKey(MediaFormat.KEY_SAMPLE_RATE)) format.getInteger(MediaFormat.KEY_SAMPLE_RATE) else null,
        if (format.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) format.getInteger(MediaFormat.KEY_CHANNEL_COUNT) else null,
    )

    private fun <T> withTrack(uri: Uri, use: (MediaExtractor, MediaFormat) -> T): T {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(context, uri, null)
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
        extractor: MediaExtractor,
        codec: MediaCodec,
        inputFormat: MediaFormat,
        onRate: (Int) -> Unit,
        isStopped: () -> Boolean,
        onChunk: (DecodedChunk) -> Boolean,
    ): Int {
        val info = MediaCodec.BufferInfo()
        var output = AudioDecoder.OutputLayout.from(codec.outputFormat, inputFormat)
        var rateSent = false
        var inputDone = false
        val inputTimes = DecoderInputTimes()
        while (true) {
            if (isStopped()) throw AudioDecodeException("Stopped")
            // Fill every free input buffer, then wait for decoded audio.
            while (!inputDone) {
                val inIndex = codec.dequeueInputBuffer(0)
                if (inIndex < 0) break
                val buffer = codec.getInputBuffer(inIndex)!!
                val size = extractor.readSampleData(buffer, 0)
                if (size < 0) {
                    codec.queueInputBuffer(inIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                    inputDone = true
                } else {
                    codec.queueInputBuffer(inIndex, 0, size, inputTimes.next(extractor.sampleTime), 0)
                    extractor.advance()
                }
            }
            val outIndex = codec.dequeueOutputBuffer(info, TIMEOUT_US)
            when {
                outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> output = AudioDecoder.OutputLayout.from(codec.outputFormat, inputFormat)
                outIndex >= 0 -> {
                    if (!rateSent) {
                        onRate(output.sampleRate)
                        rateSent = true
                    }
                    var goesOn = true
                    if (info.size > 0) {
                        val buffer = codec.getOutputBuffer(outIndex)!!.order(ByteOrder.nativeOrder())
                        buffer.position(info.offset)
                        buffer.limit(info.offset + info.size)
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

    private companion object {
        const val AUDIO_MIME_PREFIX = "audio/"

        /** How long to wait for decoded audio; input buffers are only polled. */
        const val TIMEOUT_US = 10_000L
    }
}
