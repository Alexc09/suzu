package dev.musicplayer.music_player.analysis

import android.content.Context
import android.media.AudioFormat
import android.media.MediaFormat
import android.net.Uri
import android.util.Log

/** The song could not be decoded (no audio track, unsupported encoding, codec error). */
open class AudioDecodeException(message: String, cause: Throwable? = null) : Exception(message, cause)

/** The decoded audio's rate, and its length in frames when the file declares it. */
data class DecodedFormat(val sampleRate: Int, val expectedFrames: Long?)

/** One decoded chunk with all its channels: interleaved samples, frame count, channel count. */
typealias InterleavedChunk = (FloatArray, Int, Int) -> Unit

/**
 * Decodes a song to float PCM at the file's own rate: MP3 files in the app's own process with
 * [mp3] (libmp3decoder.so; MediaCodec's software MP3 decoder runs in another process and was about
 * about 35x slower on a Galaxy S23), everything else, and any MP3 [mp3] can't open or decode from its start, with
 * the platform decoder (MediaExtractor + MediaCodec). It averages the channels (Essentia's MonoMixer "mix": (L+R)/2) and hands each
 * mono chunk to [onMono] as it arrives, so the full-rate song is never held in memory. A caller
 * that needs every channel (the loudness meter) also gets each chunk before mixing, interleaved.
 *
 * With [sideBySide], several platform decoders read a song at once ([SideBySideReader]). The chunks
 * are those of one read (but for an AAC decoder's made-up noise, see there), and a song that can't be
 * read that way is read from start to end.
 */
open class AudioDecoder(
    private val context: Context,
    private val mp3: Mp3Opener? = NativeMp3.opener(context),
    private val sideBySide: SideBySideSettings? = null,
) {

    /**
     * Returns the file's sample rate after the last chunk went to [onMono]. [onInterleaved] gets
     * the same chunk first with all its channels (samples, frames, channel count), as float.
     */
    open fun decode(
        uri: Uri,
        onFormat: (DecodedFormat) -> Unit,
        onMono: (FloatArray, Int) -> Unit,
        onInterleaved: InterleavedChunk? = null,
    ): Int {
        mp3?.let { opener -> decodeMp3(opener, uri, onFormat, onMono, onInterleaved)?.let { return it } }
        return decodeWithMediaCodec(uri, onFormat, onMono, onInterleaved)
    }

    /**
     * Decodes with [opener]; null when the song is not an MP3 or the decoder failed before sending any
     * audio (the caller then uses MediaCodec). A failure after that throws [AudioDecodeException]:
     * the callbacks already have part of the song.
     */
    private fun decodeMp3(
        opener: Mp3Opener,
        uri: Uri,
        onFormat: (DecodedFormat) -> Unit,
        onMono: (FloatArray, Int) -> Unit,
        onInterleaved: InterleavedChunk?,
    ): Int? {
        val stream = try {
            opener.open(uri)
        } catch (e: Exception) {
            Log.w(TAG, "The in-app MP3 decoder could not open the song; using MediaCodec", e)
            null
        } ?: return null
        stream.use {
            val channels = it.channels
            val interleaved = FloatArray(MP3_CHUNK_FRAMES * channels)
            val mono = FloatArray(MP3_CHUNK_FRAMES)
            val first = try {
                it.read(interleaved, MP3_CHUNK_FRAMES)
            } catch (e: AudioDecodeException) {
                Log.w(TAG, "The in-app MP3 decoder failed at the start; using MediaCodec", e)
                return null
            }
            if (first == 0) return null
            onFormat(DecodedFormat(it.sampleRate, it.declaredFrames))
            var frames = first
            while (frames > 0) {
                onInterleaved?.invoke(interleaved, frames, channels)
                mixToMono(interleaved, frames, channels, mono)
                onMono(mono, frames)
                frames = it.read(interleaved, MP3_CHUNK_FRAMES)
            }
            return it.sampleRate
        }
    }

    /** The platform decoder; open so tests can see when it is used. */
    protected open fun decodeWithMediaCodec(
        uri: Uri,
        onFormat: (DecodedFormat) -> Unit,
        onMono: (FloatArray, Int) -> Unit,
        onInterleaved: InterleavedChunk?,
    ): Int {
        val reader = MediaCodecReader(context)
        val song = ChunkSender(onFormat, onMono, onInterleaved)
        val plan = sideBySide?.let { SideBySidePlan.of(it, reader.facts(uri)) }
        if (plan != null) {
            val source = SectionSource { fromUs, isStopped, onChunk -> reader.read(uri, fromUs, isStopped = isStopped, onChunk = onChunk) }
            val isWhole = SideBySideReader(source, plan.decoders, plan.sectionUs).read(
                plan.durationUs,
                onProblem = { Log.w(TAG, "$it; reading the song from start to end") },
            ) { chunk ->
                song.sendFormat(chunk.sampleRate, plan.durationUs)
                song.send(chunk)
            }
            if (isWhole && song.sampleRate > 0) return song.sampleRate
        }
        // From start to end. What was already sent is decoded again but not sent again.
        song.skipWhatWasSent()
        return reader.read(uri, onFormat = { sampleRate, facts -> song.sendFormat(sampleRate, facts.durationUs) }) { chunk ->
            song.send(chunk)
            true
        }
    }

    /** How one decoded buffer is laid out: interleaved channels, 16-bit, 32-bit or float. */
    internal class OutputLayout(val sampleRate: Int, val channels: Int, val encoding: Int) {
        val bytesPerSample = when (encoding) {
            AudioFormat.ENCODING_PCM_16BIT -> 2
            AudioFormat.ENCODING_PCM_FLOAT, AudioFormat.ENCODING_PCM_32BIT -> 4
            else -> throw AudioDecodeException("Unsupported PCM encoding $encoding")
        }

        private var floats = FloatArray(0)
        private var shorts = ShortArray(0)
        private var ints = IntArray(0)

        /** Reads the whole buffer in one bulk copy, as interleaved float (reused per chunk). */
        fun read(buffer: java.nio.ByteBuffer, frames: Int): FloatArray {
            val count = frames * channels
            if (floats.size < count) floats = FloatArray(count)
            when (encoding) {
                AudioFormat.ENCODING_PCM_16BIT -> {
                    if (shorts.size < count) shorts = ShortArray(count)
                    buffer.asShortBuffer().get(shorts, 0, count)
                    for (i in 0 until count) floats[i] = shorts[i] / SHORT_SCALE
                }
                AudioFormat.ENCODING_PCM_32BIT -> {
                    if (ints.size < count) ints = IntArray(count)
                    buffer.asIntBuffer().get(ints, 0, count)
                    for (i in 0 until count) floats[i] = (ints[i] / INT_SCALE).toFloat()
                }
                else -> buffer.asFloatBuffer().get(floats, 0, count)
            }
            return floats
        }

        companion object {
            fun from(format: MediaFormat, fallback: MediaFormat): OutputLayout {
                fun int(key: String): Int? =
                    if (format.containsKey(key)) format.getInteger(key)
                    else if (fallback.containsKey(key)) fallback.getInteger(key) else null
                val rate = int(MediaFormat.KEY_SAMPLE_RATE) ?: throw AudioDecodeException("Unknown sample rate")
                val channels = int(MediaFormat.KEY_CHANNEL_COUNT) ?: throw AudioDecodeException("Unknown channel count")
                val encoding = if (format.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                    format.getInteger(MediaFormat.KEY_PCM_ENCODING)
                } else {
                    AudioFormat.ENCODING_PCM_16BIT // MediaCodec's default when the key is absent
                }
                if (channels < 1) throw AudioDecodeException("Bad channel count $channels")
                return OutputLayout(rate, channels, encoding)
            }
        }
    }

    companion object {
        /** Averages the [channels] of interleaved [floats] into [mono]. */
        fun mixToMono(floats: FloatArray, frames: Int, channels: Int, mono: FloatArray) {
            if (channels == 1) {
                System.arraycopy(floats, 0, mono, 0, frames)
                return
            }
            for (f in 0 until frames) {
                var sum = 0f
                val base = f * channels
                for (c in 0 until channels) sum += floats[base + c]
                // Two channels: (L+R)/2 in float32, exactly as numpy's mean over float32.
                mono[f] = sum / channels
            }
        }

        /**
         * Whether to ask the decoder for float output (as ffmpeg gives Essentia). Only for the lossy
         * formats whose decoders really send float. Others (seen on a Galaxy S23, Android 16: WAV
         * through c2.android.raw.decoder, FLAC through c2.sec.flac.decoder) report float in their
         * output format but still send 16-bit samples, which read as float are half the song's
         * length and full of NaN. Without the request they report 16-bit honestly; 16-bit loses
         * nothing for 16-bit sources. What the analysis hears must not change, so a caller that wants
         * more bits says so itself ([FloatDecoders]).
         */
        fun asksForFloat(mime: String): Boolean = mime in FLOAT_OUTPUT_MIMES

        private val FLOAT_OUTPUT_MIMES = setOf("audio/mpeg", "audio/mp4a-latm")
        private const val TAG = "AudioDecoder"
        /** Frames per chunk from the in-app MP3 decoder (about 0.1 s). */
        private const val MP3_CHUNK_FRAMES = 4096
        private const val SHORT_SCALE = 32768f
        private const val INT_SCALE = 2147483648.0
    }
}
