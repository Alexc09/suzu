package dev.musicplayer.music_player.tageditor

import java.io.File
import java.security.MessageDigest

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

/**
 * What the read-back check needs from the file as it was before the write. It has no picture bytes:
 * the pictures of the old and the new file together can be more than the memory the app may use.
 */
data class TagsBeforeWrite(
    val properties: Map<String, List<String>>,
    val audioLengthMs: Int,
    val pictures: List<PictureChecksum>,
) {
    constructor(file: FileTagSnapshot) : this(file.properties, file.audioLengthMs, file.pictures.map(::PictureChecksum))
}

/** The size and SHA-256 of a picture's bytes. */
data class PictureChecksum(val sizeBytes: Int, val sha256: String) {
    constructor(picture: CoverPicture) : this(
        picture.data.size,
        MessageDigest.getInstance("SHA-256").digest(picture.data).joinToString("") { "%02x".format(it) },
    )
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
