package dev.musicplayer.music_player.songfile

/** A phone that has every codec, unless told otherwise. */
class MadeUpCodecs(
    var decoders: Set<String> = setOf("audio/alac"),
    var encodesAac: (sampleRateHz: Int, channels: Int, bitsPerSecond: Int) -> Boolean = { _, _, _ -> true },
    var encodesOpus: (channels: Int, bitsPerSecond: Int) -> Boolean = { _, _ -> true },
) : PhoneCodecs {
    override fun canEncodeAac(sampleRateHz: Int, channels: Int, bitsPerSecond: Int) = encodesAac(sampleRateHz, channels, bitsPerSecond)
    override fun canEncodeOpus(channels: Int, bitsPerSecond: Int) = encodesOpus(channels, bitsPerSecond)
    override fun canDecode(mimeType: String) = mimeType in decoders
}
