package dev.musicplayer.music_player.songfile

import android.net.Uri

/** What a song's file says about itself, without decoding it. */
data class SongHeader(
    /** By the file's content, as [SongFileType][dev.musicplayer.music_player.songwrite.SongFileType] names it; empty when not known. */
    val type: String,
    /** Of the sound in the file, as Android names it: an M4A can hold AAC or ALAC. */
    val trackMimeType: String,
    val sampleRateHz: Int,
    val channels: Int,
    /** Null when the file does not say. */
    val lengthUs: Long?,
    /** The bits per sample that a FLAC or a WAV really has. 16 for every other song, also for an ALAC with more. */
    val realBits: Int = SampleBits.SIXTEEN.count,
)

/**
 * How long a song's file says it is. [isExact]: a decoder that gives clearly less has not read the whole song. False for
 * an MP3, whose length may be a guess from its size.
 */
data class DeclaredLength(val frames: Long, val isExact: Boolean)

/** A file that was written to since the last look has another one. */
data class SongStamp(val bytes: Long, val modifiedNs: Long)

/**
 * The song that is saved, opened once: all reads are of the same file, also when another one takes its name meanwhile.
 * Any exception of these functions means that the song can't be read. One read at a time.
 */
interface OpenSong : AutoCloseable {
    /** Looks anew each time. */
    fun stamp(): SongStamp

    fun header(): SongHeader

    /**
     * The whole song. [onLength] comes first, with what the file declares, or null. [isCancelled] is asked also while the
     * decoder gives nothing; once it says so, any exception comes out.
     *
     * With 24 [bits] all pieces have more than 16 real ones. When this phone can't give them, an
     * [OnlySixteenBitsException][dev.musicplayer.music_player.analysis.OnlySixteenBitsException] comes out, maybe after
     * some pieces of silence, and the song can be decoded again with 16.
     */
    fun decode(bits: SampleBits, isCancelled: () -> Boolean, onLength: (DeclaredLength?) -> Unit, onPiece: (SoundPiece) -> Unit)

    /** To be used before [close]. */
    fun tags(): SourceTags
}

fun interface SongOpener {
    fun open(song: Uri): OpenSong
}
