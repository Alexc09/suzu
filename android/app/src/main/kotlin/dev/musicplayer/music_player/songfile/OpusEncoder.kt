package dev.musicplayer.music_player.songfile

import android.media.MediaFormat
import dev.musicplayer.music_player.songfile.SongEncodeException.Reason
import java.nio.channels.FileChannel

/** Writes sound as an Opus file with the phone's encoder, which Android has from version 10. */
internal object OpusEncoder {
    private const val NAME = "Opus"

    /** Opus in an Ogg file always counts at this rate, and Android's encoder takes no other rate above 24 kHz. */
    const val RATE_HZ = 48_000

    /** The encoder itself says how much silence it puts in front, so nothing is measured here. */
    fun open(file: FileChannel, channels: Int, bitsPerSecond: Int): SongEncoder =
        PacketEncoder(NAME, RATE_HZ, channels, OpusFile(file, channels)) { openCodec(channels, bitsPerSecond) }

    /** By its name: the phone's first Opus encoder may be one that does not take this format. */
    private fun openCodec(channels: Int, bitsPerSecond: Int): SoundCodec {
        val format = formatOf(channels, bitsPerSecond)
        val codecName = AndroidPhoneCodecs.encoderFor(format)
            ?: throw SongEncodeException(Reason.NO_ENCODER, "This phone has no $NAME encoder for $format")
        return AndroidSoundCodec.open(format, codecName)
    }

    /** What the phone's encoder is asked for. */
    fun formatOf(channels: Int, bitsPerSecond: Int): MediaFormat {
        val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_OPUS, RATE_HZ, channels)
        format.setInteger(MediaFormat.KEY_BIT_RATE, bitsPerSecond)
        return format
    }
}
