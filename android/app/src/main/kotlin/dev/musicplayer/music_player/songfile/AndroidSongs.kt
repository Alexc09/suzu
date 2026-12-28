package dev.musicplayer.music_player.songfile

import android.content.Context
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import android.system.ErrnoException
import android.system.Os
import android.system.OsConstants
import android.util.Log
import dev.musicplayer.music_player.analysis.AudioDecodeException
import dev.musicplayer.music_player.analysis.MediaCodecReader
import dev.musicplayer.music_player.analysis.NativeMp3
import dev.musicplayer.music_player.songwrite.SongFileType
import java.io.FileDescriptor
import java.io.FileInputStream
import java.io.FileNotFoundException
import java.io.IOException
import java.nio.channels.FileChannel

private const val NANOS_PER_SECOND = 1_000_000_000L

/** Size and time of an open file as they are now. Throws [ErrnoException]. */
internal fun stampOf(file: FileDescriptor): SongStamp {
    val stat = Os.fstat(file)
    val modifiedNs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
        stat.st_mtim.tv_sec * NANOS_PER_SECOND + stat.st_mtim.tv_nsec
    } else {
        stat.st_mtime * NANOS_PER_SECOND
    }
    return SongStamp(stat.st_size, modifiedNs)
}

/** Songs of the phone, by their address in the media store or in a picked folder. */
class AndroidSongs(private val context: Context) : SongOpener {
    override fun open(song: Uri): OpenSong {
        val file = context.contentResolver.openFileDescriptor(song, "r") ?: throw FileNotFoundException("Can't open the song")
        return AndroidSong(context, song, file)
    }
}

/**
 * Reads everything through [file]. The analysis' AudioDecoder would open the song anew by its address, and mixes to
 * mono besides; the decoders are the same: the app's own for MP3, Android's for the rest.
 */
private class AndroidSong(private val context: Context, private val address: Uri, private val file: ParcelFileDescriptor) : OpenSong {
    private val typeByContent: String by lazy {
        ParcelFileDescriptor.AutoCloseInputStream(fromStart()).use { SongFileType.extensionOf(named = "", it) }
    }

    /** For reads at a given place, which leave the file's own place alone. Not closed: that is [file]'s. */
    private val channel: FileChannel by lazy { FileInputStream(file.fileDescriptor).channel }
    private val hiResWav: HiResWav? by lazy { if (typeByContent == WAV) HiResWav.of(channel) else null }

    /** An ALAC counts as 16 bits: no decoder is known whose word on its float can be trusted. */
    private fun realBits(): Int = when (typeByContent) {
        FLAC -> HiResFlac.bitsOf(channel)
        WAV -> hiResWav?.realBits
        else -> null
    } ?: SampleBits.SIXTEEN.count

    override fun stamp(): SongStamp = stampOf(file.fileDescriptor)

    override fun header(): SongHeader {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(file.fileDescriptor)
            val track = (0 until extractor.trackCount).map(extractor::getTrackFormat)
                .firstOrNull { it.getString(MediaFormat.KEY_MIME).orEmpty().startsWith("audio/") }
                ?: throw AudioDecodeException("The file has no audio track")
            // An MP3 with other bytes in front of its first frame is known only to Android.
            val trackMimeType = track.getString(MediaFormat.KEY_MIME).orEmpty()
            val type = typeByContent.ifEmpty { if (trackMimeType == NativeMp3.MP3_MIME) MP3 else "" }
            val sampleRateHz = track.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            if (sampleRateHz <= 0) throw AudioDecodeException("Bad sample rate $sampleRateHz")
            return SongHeader(
                type,
                trackMimeType,
                sampleRateHz,
                track.getInteger(MediaFormat.KEY_CHANNEL_COUNT),
                if (track.containsKey(MediaFormat.KEY_DURATION)) track.getLong(MediaFormat.KEY_DURATION) else null,
                realBits(),
            )
        } finally {
            extractor.release()
        }
    }

    override fun decode(bits: SampleBits, isCancelled: () -> Boolean, onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit) {
        val hasMoreBits = bits != SampleBits.SIXTEEN
        if (hasMoreBits) hiResWav?.let { return it.read(onLength, onPiece) }
        val isMp3 = header().type == MP3
        if (isMp3 && NativeMp3.isLoaded && decodeMp3(onLength, onPiece)) return
        MediaCodecReader(context) { extractor, _ -> extractor.setDataSource(file.fileDescriptor) }.read(
            address,
            onFormat = { sampleRateHz, facts ->
                // Without what an M4A hides: it can be seconds, and the song would look cut off. Android 16 left it out
                // already, so there a song that lacks no more than that at its end is not noticed.
                val lengthUs = facts.durationUs?.let { (it - facts.hiddenUs).coerceAtLeast(0) }
                onLength(lengthUs?.let { DeclaredLength(it * sampleRateHz / MICROS_PER_SECOND, isExact = !isMp3) })
            },
            isStopped = isCancelled,
            givesUpWhenHung = true,
            floatDecoders = if (hasMoreBits) HiResFlac.floatDecoders(context, channel.takeIf { typeByContent == FLAC }) else null,
        ) { chunk ->
            onPiece(SoundPiece(chunk.samples, chunk.frames, chunk.channels, chunk.sampleRate))
            true
        }
    }

    /** False when the app's own decoder can't read the file; it gave nothing then. */
    private fun decodeMp3(onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit): Boolean {
        val info = LongArray(MP3_INFO_NUMBERS)
        val handle = NativeMp3.open(file.fd, info)
        if (handle == 0L) return false
        try {
            val (sampleRateHz, channels, declaredFrames) = info
            val samples = FloatArray(FRAMES_PER_PIECE * channels.toInt())
            var frames = NativeMp3.read(handle, samples, FRAMES_PER_PIECE)
            if (frames <= 0) {
                Log.w(TAG, "The app's own MP3 decoder gave no sound; using Android's")
                return false
            }
            onLength(if (declaredFrames >= 0) DeclaredLength(declaredFrames, isExact = false) else null)
            while (frames > 0) {
                // A piece at another rate ends the save: the decoder itself would go on at the first one.
                val otherRateHz = NativeMp3.otherSampleRate(handle)
                onPiece(SoundPiece(samples, frames, channels.toInt(), if (otherRateHz == 0) sampleRateHz.toInt() else otherRateHz))
                frames = NativeMp3.read(handle, samples, FRAMES_PER_PIECE)
            }
            if (frames < 0) throw AudioDecodeException("The MP3 decoder failed (read error or a change of channel count)")
            return true
        } finally {
            NativeMp3.close(handle)
        }
    }

    override fun tags(): SourceTags = TagLibSourceTags(::fromStart)

    /** All copies of a descriptor share one place in the file, so it is put back to the start. */
    private fun fromStart(): ParcelFileDescriptor {
        val copy = file.dup()
        try {
            Os.lseek(copy.fileDescriptor, 0, OsConstants.SEEK_SET)
        } catch (e: ErrnoException) {
            copy.close()
            throw IOException("The song can't be read from its start", e)
        }
        return copy
    }

    override fun close() = file.close()

    private companion object {
        const val TAG = "SongFile"
        const val MP3 = "mp3"
        const val FLAC = "flac"
        const val WAV = "wav"
        const val MICROS_PER_SECOND = 1_000_000L

        /** Rate, channels, declared frames. */
        const val MP3_INFO_NUMBERS = 3
        const val FRAMES_PER_PIECE = 4096
    }
}
