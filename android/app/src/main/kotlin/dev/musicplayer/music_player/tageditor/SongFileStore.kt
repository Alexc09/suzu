package dev.musicplayer.music_player.tageditor

import java.io.File
import java.io.InputStream

/** A song's file as the media store knows it. */
data class SongFileInfo(
    val mediaStoreId: Long,
    val displayName: String,
    /** The file path (`MediaStore.MediaColumns.DATA`), for the media scanner. */
    val dataPath: String,
    val sizeBytes: Long,
)

/** The song files on the phone, behind a seam so the safe-write procedure is testable. */
interface SongFileStore {
    fun find(mediaStoreId: Long): SongFileInfo?

    /** The song whose file is at [dataPath] now. */
    fun findByPath(dataPath: String): SongFileInfo?

    /** Whether the file's storage is mounted and writable now. */
    fun isStorageWritable(song: SongFileInfo): Boolean

    /** The song's bytes. Throws IOException. */
    fun open(song: SongFileInfo): InputStream

    /** Throws what [overwrite] would when it may not or can not write the song; changes nothing. */
    fun checkWritable(song: SongFileInfo)

    /**
     * Replaces the song's bytes with [source] (truncate, write, flush, sync). Throws SecurityException without write access, IOException when
     * writing fails.
     */
    fun overwrite(song: SongFileInfo, source: File)
}
