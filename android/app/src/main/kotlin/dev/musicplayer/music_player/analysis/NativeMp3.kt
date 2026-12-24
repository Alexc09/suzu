package dev.musicplayer.music_player.analysis

import android.content.ContentResolver
import android.content.Context
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.util.Log
import java.io.File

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

/** dr_mp3 through JNI (src/main/cpp/mp3decoder). Names must match mp3_decoder_jni.cpp. */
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
    external fun open(fd: Int, info: LongArray): Long

    /** Interleaved frames written to [out], 0 at the end, -1 on error. */
    external fun read(handle: Long, out: FloatArray, maxFrames: Int): Int

    /**
     * The first sample rate other than that of [open] among the frames read so far; 0 while there is none. The song
     * analysis does not ask.
     */
    external fun otherSampleRate(handle: Long): Int

    external fun close(handle: Long)

    /** Opens songs whose MediaStore type is MP3; null when the library did not load. */
    fun opener(context: Context): Mp3Opener? {
        if (!isLoaded) return null
        val resolver = context.contentResolver
        return Mp3Opener { uri ->
            // A file:// uri is the trim page's cut copy in the cache, which the media store does not know.
            val isFile = uri.scheme == ContentResolver.SCHEME_FILE
            val isMp3 = if (isFile) uri.path.orEmpty().endsWith(".mp3", ignoreCase = true) else resolver.getType(uri) == MP3_MIME
            if (!isMp3) return@Mp3Opener null
            val file = if (isFile) {
                ParcelFileDescriptor.open(File(uri.path!!), ParcelFileDescriptor.MODE_READ_ONLY)
            } else {
                resolver.openFileDescriptor(uri, "r")
            } ?: return@Mp3Opener null
            val info = LongArray(3)
            val handle = try {
                open(file.fd, info)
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
