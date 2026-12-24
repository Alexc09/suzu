package dev.musicplayer.music_player.songfile

import android.net.Uri

/** What a song's file says about itself, without decoding it. */
data class SongHeader(
    /** By the file's content, as [SongFileType][dev.musicplayer.music_player.songwrite.SongFileType] names it; empty when not known. */
    val type: String,
    val sampleRateHz: Int,
    val channels: Int,
    /** Null when the file does not say. */
    val lengthUs: Long?,
)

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

    /** The whole song. [onLength] comes first, with the frames the file declares, or null. */
    fun decode(onLength: (Long?) -> Unit, onPiece: (SoundPiece) -> Unit)

    /** To be used before [close]. */
    fun tags(): SourceTags
}

fun interface SongOpener {
    fun open(song: Uri): OpenSong
}
