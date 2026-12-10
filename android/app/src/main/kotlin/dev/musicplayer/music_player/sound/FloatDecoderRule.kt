package dev.musicplayer.music_player.sound

import android.content.Context
import androidx.annotation.OptIn
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.util.UnstableApi
import androidx.media3.common.util.Util
import java.nio.ByteBuffer
import java.util.concurrent.ConcurrentHashMap

/**
 * Which decoders the player asks for float sound, so a hi-res song keeps more than 16 bits.
 *
 * Only FLAC files with more than 16 bits per sample, and only from Android's own software FLAC
 * decoders ([FLOAT_DECODERS]), whose code turns the samples into float. Other decoders keep
 * their 16-bit output: some claim float but still send 16-bit (seen on a Galaxy S23, Android 16:
 * c2.sec.flac.decoder), which played as float is loud noise; and MP3, AAC and 16-bit FLAC have
 * nothing above 16 bits to keep, so they play bit for bit as before. WAV and AIFF need no decoder:
 * the sink gets the file's own samples.
 *
 * A decoder that sends sound no FLAC decoder can make ([isFalseFloat]) goes on [falseFloatDecoders]
 * and is asked for 16-bit from then on.
 */
@OptIn(UnstableApi::class)
class FloatDecoderRule(private val falseFloatDecoders: FalseFloatDecoders) {
    /** Whether [decoderName] is asked for float for a song in [format]. */
    fun asksForFloat(decoderName: String, format: Format): Boolean =
        isHiResFlac(format) && decoderName in FLOAT_DECODERS && !falseFloatDecoders.contains(decoderName)

    /** [decoders] with the decoders asked for float first (else in the same order), for [format]. */
    fun <T> withFloatDecodersFirst(decoders: List<T>, format: Format, nameOf: (T) -> String): List<T> {
        if (!isHiResFlac(format)) return decoders
        val (float, others) = decoders.partition { asksForFloat(nameOf(it), format) }
        return float + others
    }

    /** The decoder said float but sent something else: never ask it for float again. */
    fun onFalseFloat(decoderName: String) = falseFloatDecoders.add(decoderName)

    companion object {
        /** AOSP's software FLAC decoders: C2SoftFlacDec converts to float itself. */
        val FLOAT_DECODERS = setOf("c2.android.flac.decoder", "OMX.google.flac.decoder")

        fun isHiResFlac(format: Format): Boolean =
            format.sampleMimeType == MimeTypes.AUDIO_FLAC && Util.isEncodingHighResolutionPcm(format.pcmEncoding)

        /**
         * Whether float sound from a FLAC decoder can't be real: a FLAC decoder's float is the
         * file's whole numbers scaled into −1…1, so any sample outside it, or not a number, means
         * the bytes are something else (16-bit pairs read as float give NaN and huge values within
         * the first moments of music). Reads [buffer] without moving it.
         */
        fun isFalseFloat(buffer: ByteBuffer): Boolean {
            var at = buffer.position()
            val end = buffer.limit() - Float.SIZE_BYTES
            while (at <= end) {
                val sample = buffer.getFloat(at)
                if (!(sample >= -1f && sample <= 1f)) return true
                at += Float.SIZE_BYTES
            }
            return false
        }
    }
}

/** Decoders that claimed float and sent something else; kept across restarts. Any thread. */
class FalseFloatDecoders(private val load: () -> Set<String>, private val save: (Set<String>) -> Unit) {
    private val names: MutableSet<String> by lazy { ConcurrentHashMap.newKeySet<String>().apply { addAll(load()) } }

    fun contains(name: String): Boolean = name in names

    fun add(name: String) {
        if (names.add(name)) save(names.toSet())
    }

    companion object {
        private const val PREFS = "false_float_decoders"
        private const val KEY = "names"

        fun of(context: Context): FalseFloatDecoders {
            val prefs = context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            return FalseFloatDecoders(
                load = { prefs.getStringSet(KEY, emptySet()).orEmpty().toSet() },
                save = { prefs.edit().putStringSet(KEY, it).apply() },
            )
        }
    }
}

/** A decoder sent false float sound (see [FloatDecoderRule.isFalseFloat]); it now gets 16-bit. */
class FalseFloatException(decoderName: String) :
    RuntimeException("Decoder $decoderName said float but sent other data; it will be asked for 16-bit")
