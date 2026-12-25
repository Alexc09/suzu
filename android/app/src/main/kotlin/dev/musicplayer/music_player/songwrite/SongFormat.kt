package dev.musicplayer.music_player.songwrite

/**
 * The song file types the app can change or make. A new type starts here; the compiler then asks
 * each `when` over the types for its answer.
 */
enum class SongFormat(
    /** Every ending a file of this type may have, lower case; the usual one first. */
    val extensions: Set<String>,
    /** Whether TagLib writes this type safely. */
    val canEditTags: Boolean,
) {
    MP3(setOf("mp3"), canEditTags = true),
    M4A(setOf("m4a", "mp4"), canEditTags = true),
    FLAC(setOf("flac"), canEditTags = true),
    OGG(setOf("ogg", "oga", "opus"), canEditTags = true),
    WAV(setOf("wav"), canEditTags = false),
    ;

    /** The ending of a file whose name doesn't fit its type. */
    val usualExtension: String = extensions.first()

    companion object {
        /** The type with this ending (lower case), or null for one the app neither changes nor makes. */
        fun ofExtension(extension: String): SongFormat? = entries.find { extension in it.extensions }

        /** The ending of [fileName] in lower case, without the dot; empty when it has none. */
        fun extensionOf(fileName: String): String = fileName.substringAfterLast('.', "").lowercase()
    }
}
