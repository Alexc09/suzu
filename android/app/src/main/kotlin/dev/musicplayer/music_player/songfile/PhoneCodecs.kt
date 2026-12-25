package dev.musicplayer.music_player.songfile

import android.media.MediaCodecList
import android.media.MediaFormat

/** What this phone can encode and decode, asked before a song is saved. */
interface PhoneCodecs {
    fun canEncodeAac(sampleRateHz: Int, channels: Int, bitsPerSecond: Int): Boolean

    fun canEncodeOpus(channels: Int, bitsPerSecond: Int): Boolean

    fun canDecode(mimeType: String): Boolean
}

internal object AndroidPhoneCodecs : PhoneCodecs {
    override fun canEncodeAac(sampleRateHz: Int, channels: Int, bitsPerSecond: Int): Boolean =
        encoderFor(AacEncoder.formatOf(sampleRateHz, channels, bitsPerSecond)) != null

    override fun canEncodeOpus(channels: Int, bitsPerSecond: Int): Boolean =
        encoderFor(OpusEncoder.formatOf(channels, bitsPerSecond)) != null

    /** The name of an encoder that takes [format], for [AndroidSoundCodec.open]. Null when the phone has none. */
    fun encoderFor(format: MediaFormat): String? = codecs().findEncoderForFormat(format)

    override fun canDecode(mimeType: String): Boolean =
        codecs().codecInfos.any { codec -> !codec.isEncoder && codec.supportedTypes.any { it.equals(mimeType, ignoreCase = true) } }

    /** Those that MediaCodec opens by their type too. */
    private fun codecs() = MediaCodecList(MediaCodecList.REGULAR_CODECS)
}
