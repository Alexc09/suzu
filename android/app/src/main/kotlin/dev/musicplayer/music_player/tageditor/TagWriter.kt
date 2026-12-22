package dev.musicplayer.music_player.tageditor

import java.io.File

/**
 * One picture inside a song file (ID3 APIC, MP4 `covr`, FLAC/Ogg PICTURE), byte for byte.
 * [pictureType] is TagLib's name ("Front Cover", "Back Cover", …); empty from an M4A, which keeps none.
 */
class CoverPicture(
    val data: ByteArray,
    val mimeType: String,
    val pictureType: String = FRONT_COVER,
    val description: String = "",
) {
    fun sameAs(other: CoverPicture): Boolean =
        mimeType == other.mimeType && pictureType == other.pictureType &&
            description == other.description && data.contentEquals(other.data)

    companion object {
        const val FRONT_COVER = "Front Cover"
    }
}

/** What the read-back check needs from a file. */
data class FileTagSnapshot(
    val properties: Map<String, List<String>>,
    val audioLengthMs: Int,
    val pictures: List<CoverPicture>,
) {
    val pictureCount: Int get() = pictures.size
}

/** Reads and writes tags of a local file (the app's own work copy). Never call on the main thread. */
interface TagWriter {
    /** Null when the file can't be read as audio with tags. */
    fun read(file: File): FileTagSnapshot?

    /**
     * Replaces the file's whole tag with [properties] and, when [pictures] is not null, its
     * pictures with exactly [pictures] (empty removes every cover). False when TagLib refused.
     */
    fun write(file: File, properties: Map<String, List<String>>, pictures: List<CoverPicture>?): Boolean
}
