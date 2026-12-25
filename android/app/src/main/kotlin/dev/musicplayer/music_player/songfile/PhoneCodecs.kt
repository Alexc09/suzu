package dev.musicplayer.music_player.songfile

import android.media.MediaCodecList

/** What this phone can encode and decode, asked before a song is saved. */
interface PhoneCodecs {
    fun canEncodeAac(sampleRateHz: Int, channels: Int, bitsPerSecond: Int): Boolean

    fun canDecode(mimeType: String): Boolean
}

internal object AndroidPhoneCodecs : PhoneCodecs {
    override fun canEncodeAac(sampleRateHz: Int, channels: Int, bitsPerSecond: Int): Boolean =
        codecs().findEncoderForFormat(AacEncoder.formatOf(sampleRateHz, channels, bitsPerSecond)) != null

    override fun canDecode(mimeType: String): Boolean =
        codecs().codecInfos.any { codec -> !codec.isEncoder && codec.supportedTypes.any { it.equals(mimeType, ignoreCase = true) } }

    /** Those that MediaCodec opens by their type. */
    private fun codecs() = MediaCodecList(MediaCodecList.REGULAR_CODECS)
}
