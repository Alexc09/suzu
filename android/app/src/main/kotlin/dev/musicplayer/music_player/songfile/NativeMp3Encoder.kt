package dev.musicplayer.music_player.songfile

import android.util.Log

/**
 * The MP3 encoder behind [Mp3Encoder] (or a fake in tests). `write`, `finish` and `infoFrame` return the
 * bytes they put in `out`, or a negative error code (mp3_encoder.h). `out` needs [OUT_BYTES].
 */
internal interface Mp3EncoderLibrary {
    val isLoaded: Boolean

    /** A handle for the other calls; 0 when MP3 can't have this sample rate or channel count. */
    fun open(sampleRate: Int, channels: Int): Long

    /** Encodes [frames] (at most [MAX_WRITE_FRAMES]) of the interleaved [samples], from [firstFrame] on. */
    fun write(handle: Long, samples: FloatArray, firstFrame: Int, frames: Int, out: ByteArray): Int

    fun finish(handle: Long, out: ByteArray): Int

    /** After [finish]: the frame that goes over the empty first one. */
    fun infoFrame(handle: Long, out: ByteArray): Int

    fun close(handle: Long)

    companion object {
        /** kMaxFrames in mp3_encoder_jni.cpp. */
        const val MAX_WRITE_FRAMES = 4096

        /** More than the library ever asks for (12,321). */
        const val OUT_BYTES = 16 * 1024
    }
}

/** LAME through JNI (src/main/cpp/mp3encoder). Names must match mp3_encoder_jni.cpp. */
internal object NativeMp3Encoder : Mp3EncoderLibrary {
    override val isLoaded: Boolean by lazy {
        try {
            System.loadLibrary("mp3encoder")
            true
        } catch (e: UnsatisfiedLinkError) {
            Log.w("NativeMp3Encoder", "libmp3encoder.so not available", e)
            false
        }
    }

    external override fun open(sampleRate: Int, channels: Int): Long

    external override fun write(handle: Long, samples: FloatArray, firstFrame: Int, frames: Int, out: ByteArray): Int

    external override fun finish(handle: Long, out: ByteArray): Int

    external override fun infoFrame(handle: Long, out: ByteArray): Int

    external override fun close(handle: Long)
}
