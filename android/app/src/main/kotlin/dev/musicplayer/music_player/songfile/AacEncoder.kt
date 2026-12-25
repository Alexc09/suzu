package dev.musicplayer.music_player.songfile

import android.media.MediaCodecInfo.CodecProfileLevel
import android.media.MediaFormat
import android.util.Log
import java.io.IOException
import java.nio.channels.FileChannel

/** Writes sound as an M4A with the phone's AAC encoder. */
internal object AacEncoder {
    private const val TAG = "SongFile"
    private const val NAME = "AAC"

    /** What Android's own encoder puts in front (1,024 + 576 frames): `DELAY_AAC` in its source, aacenc_lib.cpp. */
    private const val USUAL_SILENCE_FRAMES = 1_600

    fun open(file: FileChannel, sampleRateHz: Int, channels: Int, bitsPerSecond: Int): SongEncoder {
        val codec = { openCodec(sampleRateHz, channels, bitsPerSecond) }
        val silence = silenceInFront(sampleRateHz, channels, codec)
        val m4a = M4aFile(file, sampleRateHz, channels, bitsPerSecond, silence)
        return PacketEncoder(NAME, sampleRateHz, channels, m4a, openCodec = codec)
    }

    /** Android does not say how much it is, and phone makers have their own encoders, so it is measured before each song. */
    private fun silenceInFront(sampleRateHz: Int, channels: Int, openCodec: () -> SoundCodec): Int {
        val aac = KeptAac(sampleRateHz, channels)
        PacketEncoder(NAME, sampleRateHz, channels, aac, openCodec = openCodec).use {
            it.write(EncoderSilence.testSound(channels), EncoderSilence.TEST_FRAMES)
            it.finish()
        }
        val measured = try {
            aac.decoded().let { EncoderSilence.framesInFront(it.samples, it.channels) }
        } catch (e: IOException) {
            Log.w(TAG, "The AAC test sound could not be decoded", e)
            null
        } catch (e: IllegalStateException) {
            Log.w(TAG, "The AAC decoder failed on the test sound", e)
            null
        }
        if (measured == null) Log.w(TAG, "The silence of the AAC encoder is not known; using the usual one")
        return measured ?: USUAL_SILENCE_FRAMES
    }

    private fun openCodec(sampleRateHz: Int, channels: Int, bitsPerSecond: Int): SoundCodec {
        val format = formatOf(sampleRateHz, channels, bitsPerSecond)
        return AndroidSoundCodec.open(format, AndroidPhoneCodecs.encoderFor(format))
    }

    /** What the phone's encoder is asked for. */
    fun formatOf(sampleRateHz: Int, channels: Int, bitsPerSecond: Int): MediaFormat {
        val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, sampleRateHz, channels)
        format.setInteger(MediaFormat.KEY_AAC_PROFILE, CodecProfileLevel.AACObjectLC)
        format.setInteger(MediaFormat.KEY_BIT_RATE, bitsPerSecond)
        return format
    }
}
