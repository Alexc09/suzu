package dev.musicplayer.music_player.tageditor

import dev.musicplayer.music_player.bridge.TagFileProblem
import kotlin.math.abs

/** The tag editor's pure rules: which files may change, how edits merge, and the read-back check. */
object TagFileRules {
    /**
     * The TagLib property keys the editor reads and changes. Every other tag in a file stays.
     * LYRICS is the plain lyrics (ID3 USLT, MP4 `©lyr`, Vorbis/FLAC LYRICS).
     */
    val EDITABLE_KEYS = listOf("TITLE", "ARTIST", "ALBUM", "ALBUMARTIST", "GENRE", "DATE", "TRACKNUMBER", "LYRICS")

    // TagLib can write these safely and they are the formats the design names (brief C4).
    // WAV, WMA, raw AAC and anything else are refused before any copy is made.
    private val SUPPORTED_EXTENSIONS = setOf("mp3", "m4a", "mp4", "flac", "ogg", "oga", "opus")

    private val MP4_EXTENSIONS = setOf("m4a", "mp4")

    /** Android 11 (API 30): the first version with `MediaStore.createWriteRequest`. */
    const val FIRST_WRITABLE_SDK = 30

    fun extensionOf(fileName: String): String = fileName.substringAfterLast('.', "").lowercase()

    fun isSupportedFileType(fileName: String): Boolean = extensionOf(fileName) in SUPPORTED_EXTENSIONS

    fun isMp4(fileName: String): Boolean = extensionOf(fileName) in MP4_EXTENSIONS

    /** Why [fileName] can't be changed on Android [sdkInt] at all, or null when it may be tried. */
    fun problemBeforeWriting(fileName: String, sdkInt: Int): TagFileProblem? = when {
        !isSupportedFileType(fileName) -> TagFileProblem.UNSUPPORTED_FILE_TYPE
        sdkInt < FIRST_WRITABLE_SDK -> TagFileProblem.ANDROID_TOO_OLD
        else -> null
    }

    /** Whether the cache has room for the backup copy and the work copy. */
    fun hasRoomForCopies(freeBytes: Long, fileSizeBytes: Long): Boolean = freeBytes >= 2 * fileSizeBytes

    /**
     * Android's media reader may estimate a length (an MP3 without a Xing header), so a tag
     * edit may move it a little; a damaged file reads as no audio track at all.
     */
    const val ANDROID_LENGTH_TOLERANCE_MS = 250L

    /**
     * Whether Android's media reader still finds the audio, about as long as before, after a
     * write. A file it could not read before (null) is not held to it.
     */
    fun stillPlaysOnAndroid(lengthBeforeMs: Long?, lengthAfterMs: Long?): Boolean = when {
        lengthBeforeMs == null -> true
        lengthAfterMs == null -> false
        else -> abs(lengthAfterMs - lengthBeforeMs) <= ANDROID_LENGTH_TOLERANCE_MS
    }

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
     * was lost, and the audio length did not change. A value that the format keeps in its own way
     * counts as the asked one ([isSameValue]). The pictures must be exactly [pictures]
     * byte for byte when a cover was written, else as many as before.
     */
    fun readsBackAsExpected(
        before: FileTagSnapshot,
        after: FileTagSnapshot,
        edits: Map<String, List<String>>,
        pictures: List<CoverPicture>? = null,
    ): Boolean {
        val editsMatch = edits.all { (key, values) -> isSameValue(key, values, after.properties[key].orEmpty()) }
        // A tag without text may go: formats don't keep one.
        val othersKept = before.properties.filter { (key, values) -> key !in edits && values.any(String::isNotBlank) }
            .keys.all { it in after.properties }
        val picturesMatch = if (pictures == null) {
            after.pictureCount == before.pictureCount
        } else {
            after.pictures.size == pictures.size && after.pictures.zip(pictures).all { (a, b) -> a.sameAs(b) }
        }
        return editsMatch && othersKept && after.audioLengthMs == before.audioLengthMs && picturesMatch
    }

    /**
     * Whether [found] is what a file gives back for [asked]. Empty texts, spaces at the ends and the
     * kind of line end are not kept by every format. An M4A keeps a track number as numbers ("03/12"
     * is 3 of 12). TagLib shows a genre that is only a number, which ID3 tags use for their numbered
     * genres, by that genre's name, or not at all.
     */
    private fun isSameValue(key: String, asked: List<String>, found: List<String>): Boolean {
        val wanted = plain(key, asked)
        val read = plain(key, found)
        if (key == "GENRE" && wanted.any(::isNumber)) {
            return read.size <= wanted.size && read.containsAll(wanted.filterNot(::isNumber))
        }
        return wanted == read
    }

    private fun plain(key: String, values: List<String>): List<String> =
        values.map { it.replace("\r\n", "\n").replace('\r', '\n').trim() }.filter(String::isNotEmpty)
            .map { if (key == "TRACKNUMBER") plainTrackNumber(it) else it }

    private fun plainTrackNumber(text: String): String {
        val (number, total) = TRACK_NUMBER.matchEntire(text)?.destructured ?: return text
        val plainTotal = total.trimStart('0')
        return number.trimStart('0') + if (plainTotal.isEmpty()) "" else "/$plainTotal"
    }

    private fun isNumber(text: String) = text.all { it in '0'..'9' }

    private val TRACK_NUMBER = Regex("""(\d+)\s*(?:/\s*(\d*))?""")
}
