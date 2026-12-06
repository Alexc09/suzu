package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.TagFileProblem

/** The tag editor's pure rules: which files may change, how edits merge, and the read-back check. */
object TagFileRules {
    /** The TagLib property keys the editor reads and changes. Every other tag in a file stays. */
    val EDITABLE_KEYS = listOf("TITLE", "ARTIST", "ALBUM", "ALBUMARTIST", "GENRE", "DATE", "TRACKNUMBER")

    // TagLib can write these safely and they are the formats the design names (brief C4).
    // WAV, WMA, raw AAC and anything else are refused before any copy is made.
    private val SUPPORTED_EXTENSIONS = setOf("mp3", "m4a", "mp4", "flac", "ogg", "oga", "opus")

    /** Android 11 (API 30): the first version with `MediaStore.createWriteRequest`. */
    const val FIRST_WRITABLE_SDK = 30

    fun extensionOf(fileName: String): String = fileName.substringAfterLast('.', "").lowercase()

    fun isSupportedFileType(fileName: String): Boolean = extensionOf(fileName) in SUPPORTED_EXTENSIONS

    /** Why [fileName] can't be changed on Android [sdkInt] at all, or null when it may be tried. */
    fun problemBeforeWriting(fileName: String, sdkInt: Int): TagFileProblem? = when {
        !isSupportedFileType(fileName) -> TagFileProblem.UNSUPPORTED_FILE_TYPE
        sdkInt < FIRST_WRITABLE_SDK -> TagFileProblem.ANDROID_TOO_OLD
        else -> null
    }

    /** Whether the cache has room for the backup copy and the work copy. */
    fun hasRoomForCopies(freeBytes: Long, fileSizeBytes: Long): Boolean = freeBytes >= 2 * fileSizeBytes

    /** Only the editable keys of a file's full property map. */
    fun editableOnly(properties: Map<String, List<String>>): Map<String, List<String>> =
        properties.filterKeys { it in EDITABLE_KEYS }

    /**
     * The full property map to save: TagLib's save replaces the whole tag, so it starts from
     * everything the file has and changes only the edited keys. An empty list removes the key.
     */
    fun merged(existing: Map<String, List<String>>, edits: Map<String, List<String>>): Map<String, List<String>> {
        val result = LinkedHashMap(existing)
        for ((key, values) in edits) {
            if (values.isEmpty()) result.remove(key) else result[key] = values
        }
        return result
    }

    /**
     * The written copy is accepted only when each edited key reads back as asked, no other key
     * was lost, and the audio length and number of pictures did not change.
     */
    fun readsBackAsExpected(before: FileTagSnapshot, after: FileTagSnapshot, edits: Map<String, List<String>>): Boolean {
        val editsMatch = edits.all { (key, values) -> (after.properties[key] ?: emptyList()) == values }
        val othersKept = before.properties.keys.filter { it !in edits }.all { it in after.properties }
        return editsMatch && othersKept &&
            after.audioLengthMs == before.audioLengthMs &&
            after.pictureCount == before.pictureCount
    }
}
