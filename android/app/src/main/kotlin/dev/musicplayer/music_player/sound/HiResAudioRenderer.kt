package dev.musicplayer.music_player.sound

import android.content.Context
import android.media.MediaCrypto
import android.media.MediaFormat
import android.os.Handler
import androidx.annotation.OptIn
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.PlaybackException
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.Renderer
import androidx.media3.exoplayer.audio.AudioRendererEventListener
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.MediaCodecAudioRenderer
import androidx.media3.exoplayer.mediacodec.MediaCodecAdapter
import androidx.media3.exoplayer.mediacodec.MediaCodecInfo
import androidx.media3.exoplayer.mediacodec.MediaCodecSelector
import java.nio.ByteBuffer

/**
 * Media3's audio renderer, asking a decoder for float only where [rule] allows it (Media3 asks
 * every decoder once the sink takes float). For a hi-res FLAC the decoders asked for float are
 * tried first. Float that can't be real fails the song before it is heard, with
 * [FalseFloatException]; the decoder then gets 16-bit, and PlaybackService plays on.
 */
@OptIn(UnstableApi::class)
class HiResAudioRenderer(
    context: Context,
    codecAdapterFactory: MediaCodecAdapter.Factory,
    mediaCodecSelector: MediaCodecSelector,
    enableDecoderFallback: Boolean,
    eventHandler: Handler?,
    eventListener: AudioRendererEventListener?,
    private val audioSink: AudioSink,
    private val rule: FloatDecoderRule,
) : MediaCodecAudioRenderer(
    context,
    codecAdapterFactory,
    mediaCodecSelector,
    enableDecoderFallback,
    eventHandler,
    eventListener,
    audioSink,
) {
    /**
     * The song's position. Media3 keeps it still while the player is loading ("buffering"), and loads
     * only about 50 s past it. In a long silence that "Skip silence" leaves out, nothing is left to
     * hear, so the player goes to loading: it then worked through what was loaded and waited for good.
     * So here the position follows the skipped silence whenever nothing is left to hear.
     */
    override fun getPositionUs(): Long {
        val positionUs = super.getPositionUs()
        if (state == Renderer.STATE_STARTED || !audioSink.skipSilenceEnabled || audioSink.hasPendingData()) return positionUs
        // CURRENT_POSITION_NOT_SET is below every position.
        return maxOf(positionUs, audioSink.getCurrentPositionUs(isEnded))
    }

    /** The decoder now in use was asked for float (its name), else null. */
    private var floatDecoderName: String? = null

    override fun getDecoderInfos(
        mediaCodecSelector: MediaCodecSelector,
        format: Format,
        requiresSecureDecoder: Boolean,
    ): List<MediaCodecInfo> =
        rule.withFloatDecodersFirst(super.getDecoderInfos(mediaCodecSelector, format, requiresSecureDecoder), format) { it.name }

    override fun getMediaCodecConfiguration(
        codecInfo: MediaCodecInfo,
        format: Format,
        crypto: MediaCrypto?,
        codecOperatingRate: Float,
    ): MediaCodecAdapter.Configuration {
        val configuration = super.getMediaCodecConfiguration(codecInfo, format, crypto, codecOperatingRate)
        val mediaFormat = configuration.mediaFormat
        val isFloatAsked = mediaFormat.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
            mediaFormat.getInteger(MediaFormat.KEY_PCM_ENCODING) == android.media.AudioFormat.ENCODING_PCM_FLOAT
        if (isFloatAsked && !rule.asksForFloat(codecInfo.name, format)) {
            mediaFormat.setInteger(MediaFormat.KEY_PCM_ENCODING, android.media.AudioFormat.ENCODING_PCM_16BIT)
        }
        floatDecoderName = if (isFloatAsked && rule.asksForFloat(codecInfo.name, format)) codecInfo.name else null
        return configuration
    }

    override fun onCodecReleased(name: String) {
        floatDecoderName = null
        super.onCodecReleased(name)
    }

    override fun processOutputBuffer(
        positionUs: Long,
        elapsedRealtimeUs: Long,
        codec: MediaCodecAdapter?,
        buffer: ByteBuffer?,
        bufferIndex: Int,
        bufferFlags: Int,
        sampleCount: Int,
        bufferPresentationTimeUs: Long,
        isDecodeOnlyBuffer: Boolean,
        isLastBuffer: Boolean,
        format: Format,
    ): Boolean {
        val decoderName = floatDecoderName
        if (decoderName != null && codec != null && buffer != null && format.pcmEncoding == C.ENCODING_PCM_FLOAT &&
            FloatDecoderRule.isFalseFloat(buffer)
        ) {
            rule.onFalseFloat(decoderName)
            floatDecoderName = null
            throw createRendererException(
                FalseFloatException(decoderName),
                format,
                PlaybackException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
            )
        }
        return super.processOutputBuffer(
            positionUs,
            elapsedRealtimeUs,
            codec,
            buffer,
            bufferIndex,
            bufferFlags,
            sampleCount,
            bufferPresentationTimeUs,
            isDecodeOnlyBuffer,
            isLastBuffer,
            format,
        )
    }
}
