package dev.musicplayer.music_player.analysis

import android.content.Context
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.util.Log

/** An open MP3 that decodes in the app's own process (or a fake in tests). */
interface Mp3Stream : AutoCloseable {
    val sampleRate: Int
    val channels: Int
    /** Length in frames the file declares (or that its bitrate and size give), null when unknown. */
    val declaredFrames: Long?

    /**
     * Decodes up to [maxFrames] frames into [out] (interleaved, [channels] values per frame). Returns
     * the frames written, 0 at the end. Throws [AudioDecodeException] on a read or decode error.
     */
    fun read(out: FloatArray, maxFrames: Int): Int
}

/** Opens a song as an [Mp3Stream]; null when it is not an MP3 or the decoder can't read it. */
fun interface Mp3Opener {
    fun open(uri: Uri): Mp3Stream?
}

/** Which in-process MP3 decoder [NativeMp3] uses (both are in libmp3decoder.so). */
enum class Mp3Backend(val id: Int) { DR_MP3(0), MINIMP3(1) }

/** The JNI library (src/main/cpp/mp3decoder). Names must match mp3_decoder_jni.cpp. */
internal object NativeMp3 {
    val isLoaded: Boolean by lazy {
        try {
            System.loadLibrary("mp3decoder")
            true
        } catch (e: UnsatisfiedLinkError) {
            Log.w("NativeMp3", "libmp3decoder.so not available", e)
            false
        }
    }

    /** 0 when the file is not an MP3 the decoder can read; else [info] = rate, channels, declared frames (-1). */
    external fun open(fd: Int, backend: Int, info: LongArray): Long

    /** Interleaved frames written to [out], 0 at the end, -1 on error. */
    external fun read(handle: Long, out: FloatArray, maxFrames: Int): Int

    external fun close(handle: Long)

    /** Opens songs whose MediaStore type is MP3 with [backend]; null when the library did not load. */
    fun opener(context: Context, backend: Mp3Backend = Mp3Backend.DR_MP3): Mp3Opener? {
        if (!isLoaded) return null
        val resolver = context.contentResolver
        return Mp3Opener { uri ->
            if (resolver.getType(uri) != MP3_MIME) return@Mp3Opener null
            val file = resolver.openFileDescriptor(uri, "r") ?: return@Mp3Opener null
            val info = LongArray(3)
            val handle = try {
                open(file.fd, backend.id, info)
            } catch (e: Throwable) {
                file.close()
                throw e
            }
            if (handle == 0L) {
                file.close()
                null
            } else {
                Stream(handle, file, info)
            }
        }
    }

    private class Stream(private var handle: Long, private val file: ParcelFileDescriptor, info: LongArray) : Mp3Stream {
        override val sampleRate = info[0].toInt()
        override val channels = info[1].toInt()
        override val declaredFrames = info[2].takeIf { it >= 0 }

        override fun read(out: FloatArray, maxFrames: Int): Int {
            check(handle != 0L) { "The MP3 is closed" }
            val frames = read(handle, out, maxFrames)
            if (frames < 0) throw AudioDecodeException("The MP3 decoder failed (read error or a change of channel count)")
            return frames
        }

        override fun close() {
            if (handle != 0L) close(handle)
            handle = 0L
            file.close()
        }
    }

    const val MP3_MIME = "audio/mpeg"
}
