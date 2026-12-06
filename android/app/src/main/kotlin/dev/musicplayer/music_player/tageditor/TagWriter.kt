package dev.musicplayer.music_player.tageditor

import java.io.File

/** What the read-back check needs from a file. */
data class FileTagSnapshot(
    val properties: Map<String, List<String>>,
    val audioLengthMs: Int,
    val pictureCount: Int,
)

/** Reads and writes tags of a local file (the app's own work copy). Never call on the main thread. */
interface TagWriter {
    /** Null when the file can't be read as audio with tags. */
    fun read(file: File): FileTagSnapshot?

    /** Replaces the file's whole tag with [properties]. False when TagLib refused. */
    fun write(file: File, properties: Map<String, List<String>>): Boolean
}
