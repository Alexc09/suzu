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

    /** The images an M4A cover has a number for, as TagLib names them, and TagLib's name for the rest. */
    private val MP4_IMAGE_TYPES = setOf("image/jpeg", "image/png", "image/gif", "image/bmp")
    private const val MP4_UNNAMED_IMAGE_TYPE = "image/"

    /** Android 11 (API 30): the first version with `MediaStore.createWriteRequest`. */
    const val FIRST_WRITABLE_SDK = 30

    fun extensionOf(fileName: String): String = fileName.substringAfterLast('.', "").lowercase()

    fun isSupportedFileType(fileName: String): Boolean = extensionOf(fileName) in SUPPORTED_EXTENSIONS

    fun isMp4(fileName: String): Boolean = extensionOf(fileName) in MP4_EXTENSIONS

    fun isMp3(fileName: String): Boolean = extensionOf(fileName) == ID3_EXTENSION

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
     * The written copy is accepted only when each edited key reads back as asked, no value of
     * another key was lost, and the audio length did not change. A value that the format keeps in
     * its own way counts as the same ([asReadBack]). The pictures must be exactly [pictures]
     * byte for byte when a cover was written ([isKeptPicture]), else the same bytes as before. [fileName]
     * tells the type, so it must be the work copy's, which is named by what the file really holds.
     */
    fun readsBackAsExpected(
        fileName: String,
        before: TagsBeforeWrite,
        after: FileTagSnapshot,
        edits: Map<String, List<String>>,
        pictures: List<CoverPicture>? = null,
    ): Boolean {
        val isId3 = isMp3(fileName)
        val editsMatch = edits.all { (key, values) ->
            asReadBack(key, values, isId3) == plain(key, after.properties[key].orEmpty())
        }
        // A tag without text may go: formats don't keep one.
        val othersKept = before.properties.filter { (key, values) -> key !in edits && values.any(String::isNotBlank) }
            .all { (key, values) -> after.properties[key]?.let { isKept(key, values, it, isId3) } ?: false }
        val picturesMatch = if (pictures == null) {
            after.pictures.map(::PictureChecksum) == before.pictures
        } else {
            after.pictures.size == pictures.size &&
                after.pictures.zip(pictures).all { (found, asked) -> isKeptPicture(fileName, asked, found) }
        }
        return editsMatch && othersKept && after.audioLengthMs == before.audioLengthMs && picturesMatch
    }

    /**
     * Whether a file gives back the picture [asked] with everything its type can keep. MP3, FLAC and
     * Ogg/Opus keep it all. An M4A keeps the bytes and, for four kinds of image, which one it is; it
     * has no place for a picture type or a description, and TagLib gives another kind back unnamed.
     */
    private fun isKeptPicture(fileName: String, asked: CoverPicture, found: CoverPicture): Boolean {
        if (!isMp4(fileName)) return found.sameAs(asked)
        val keptMimeType = if (asked.mimeType in MP4_IMAGE_TYPES) asked.mimeType else MP4_UNNAMED_IMAGE_TYPE
        return found.mimeType == keptMimeType && found.data.contentEquals(asked.data)
    }

    /**
     * Whether [found] still has every value of a tag nobody edited. It may have more: TagLib can add
     * the one of an MP3's old ID3v1 tag again ([Id3Comments] keeps the comments from that).
     */
    private fun isKept(key: String, old: List<String>, found: List<String>, isId3: Boolean): Boolean {
        // TagLib takes a genre like "(80)Weird" apart when it moves an APE tag to ID3.
        val comparable = if (isId3 && key == "GENRE") old.filterNot { it.trimStart().startsWith("(") } else old
        val read = plain(key, found)
        // As it was, or changed by TagLib: an MP3 can also hold such a tag in a frame it leaves alone.
        return comparable.map(::listOf).all { value ->
            read.containsAll(plain(key, value)) || read.containsAll(asReadBack(key, value, isId3))
        }
    }

    /**
     * What a file gives back for [values]. Empty texts, spaces at the ends and the kind of line end
     * are not kept by every format. An M4A keeps a track number as numbers ("03/12" is 3 of 12).
     * TagLib changes three more things, only in ID3 tags (MP3): a genre that is a number becomes
     * that genre's name, or goes when there is none; the T between date and time becomes a space;
     * and the names of people are split at commas.
     */
    private fun asReadBack(key: String, values: List<String>, isId3: Boolean): List<String> = plain(
        key,
        when {
            !isId3 -> values
            key == "GENRE" -> values.map(::id3Genre)
            key == "DATE" -> values.map { it.replaceFirst('T', ' ') }
            key in ID3_PEOPLE_KEYS || key.startsWith(ID3_PERFORMER_PREFIX) -> values.flatMap { it.split(',') }
            else -> values
        },
    )

    private fun id3Genre(text: String): String {
        if (!ID3_GENRE_NUMBER.matches(text)) return text
        val number = text.trimStart().toIntOrNull() ?: return text
        return ID3_GENRE_NAMES.getOrNull(number).orEmpty()
    }

    private fun plain(key: String, values: List<String>): List<String> =
        values.map { it.replace("\r\n", "\n").replace('\r', '\n').trim() }.filter(String::isNotEmpty)
            .map { if (key == "TRACKNUMBER") plainTrackNumber(it) else it }

    private fun plainTrackNumber(text: String): String {
        val (number, total) = TRACK_NUMBER.matchEntire(text)?.destructured ?: return text
        val plainTotal = total.trimStart('0')
        return number.trimStart('0') + if (plainTotal.isEmpty()) "" else "/$plainTotal"
    }

    private val TRACK_NUMBER = Regex("""(\d+)\s*(?:/\s*(\d*))?""")

    private const val ID3_EXTENSION = "mp3"

    // As TagLib's String::toInt takes it: spaces before the number, none after it.
    private val ID3_GENRE_NUMBER = Regex("""\s*[+-]?[0-9]+""")

    /** Kept in ID3's lists of people (TIPL and TMCL). */
    private val ID3_PEOPLE_KEYS = setOf("ARRANGER", "ENGINEER", "PRODUCER", "DJMIXER", "MIXER")
    private const val ID3_PERFORMER_PREFIX = "PERFORMER:"
}
