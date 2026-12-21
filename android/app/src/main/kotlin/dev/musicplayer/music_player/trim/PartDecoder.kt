package dev.musicplayer.music_player.trim

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.AudioDecoder
import dev.musicplayer.music_player.analysis.DecoderInputTimes
import java.nio.ByteOrder

/** A song's audio track as the platform's media reader sees it. */
data class AudioTrackFacts(val mime: String, val durationUs: Long?)

/**
 * Decodes one part of a song with the platform decoder (MediaExtractor + MediaCodec) and gives
 * each chunk with its time, so several parts can decode at once on their own threads. Android's
 * software decoders take a fixed time per packet, mostly passing it between the app and the
 * decoder, so one decoder alone reads a 4-minute M4A, FLAC or Opus song slowly.
 */
class PartDecoder(private val context: Context) {

    /** The first audio track's type and declared length. Throws [AudioDecodeException]. */
    fun facts(uri: Uri): AudioTrackFacts = withTrack(uri) { _, format ->
        AudioTrackFacts(
            format.getString(MediaFormat.KEY_MIME)!!,
            if (format.containsKey(MediaFormat.KEY_DURATION)) format.getLong(MediaFormat.KEY_DURATION) else null,
        )
    }

    /**
     * Decodes [part] (from [settleUs] before its start, so the decoder has settled) and gives each
     * chunk to [onChunk]: its time (µs), interleaved samples, frames, channels and sample rate.
     * Without [withSamples] the samples are not read out (an empty array): enough to count frames.
     * Throws [AudioDecodeException].
     */
    fun decode(
        uri: Uri,
        part: SongPart,
        withSamples: Boolean = true,
        settleUs: Long = SETTLE_US,
        onChunk: (Long, FloatArray, Int, Int, Int) -> Unit,
    ) = withTrack(uri) { extractor, format ->
        if (part.startUs > 0) extractor.seekTo((part.startUs - settleUs).coerceAtLeast(0), MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
        val mime = format.getString(MediaFormat.KEY_MIME)!!
        if (AudioDecoder.asksForFloat(mime)) format.setInteger(MediaFormat.KEY_PCM_ENCODING, AudioFormat.ENCODING_PCM_FLOAT)
        val codec = MediaCodec.createDecoderByType(mime)
        try {
            codec.configure(format, null, null, 0)
            codec.start()
            pump(extractor, codec, format, part.endUs, withSamples, onChunk)
        } finally {
            runCatching { codec.stop() }
            runCatching { codec.release() }
        }
    }

    private fun <T> withTrack(uri: Uri, use: (MediaExtractor, MediaFormat) -> T): T {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(context, uri, null)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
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
        endUs: Long?,
        withSamples: Boolean,
        onChunk: (Long, FloatArray, Int, Int, Int) -> Unit,
    ) {
        val info = MediaCodec.BufferInfo()
        var output = AudioDecoder.OutputLayout.from(codec.outputFormat, inputFormat)
        var inputDone = false
        val inputTimes = DecoderInputTimes()
        while (true) {
            if (Thread.currentThread().isInterrupted) throw AudioDecodeException("Stopped")
            while (!inputDone) {
                val inIndex = codec.dequeueInputBuffer(0)
                if (inIndex < 0) break
                val size = extractor.readSampleData(codec.getInputBuffer(inIndex)!!, 0)
                val timeUs = extractor.sampleTime
                if (size < 0 || (endUs != null && timeUs >= endUs)) {
                    codec.queueInputBuffer(inIndex, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                    inputDone = true
                } else {
                    codec.queueInputBuffer(inIndex, 0, size, inputTimes.next(timeUs), 0)
                    extractor.advance()
                }
            }
            val outIndex = codec.dequeueOutputBuffer(info, TIMEOUT_US)
            if (outIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                output = AudioDecoder.OutputLayout.from(codec.outputFormat, inputFormat)
            } else if (outIndex >= 0) {
                if (info.size > 0) {
                    val frames = info.size / (output.bytesPerSample * output.channels)
                    val samples = if (withSamples) {
                        val buffer = codec.getOutputBuffer(outIndex)!!.order(ByteOrder.nativeOrder())
                        buffer.position(info.offset)
                        buffer.limit(info.offset + info.size)
                        output.read(buffer, frames)
                    } else {
                        NO_SAMPLES
                    }
                    onChunk(info.presentationTimeUs, samples, frames, output.channels, output.sampleRate)
                }
                codec.releaseOutputBuffer(outIndex, false)
                if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
            }
        }
    }

    companion object {
        /**
         * How long before its part a decoder starts: Opus needs 80 ms to settle after a jump, and
         * Android's Ogg reader can land a few hundred ms after where it was asked to.
         */
        const val SETTLE_US = 1_000_000L
        private const val TIMEOUT_US = 10_000L
        private val NO_SAMPLES = FloatArray(0)
    }
}
