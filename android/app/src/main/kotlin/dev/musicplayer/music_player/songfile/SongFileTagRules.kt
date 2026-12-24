package dev.musicplayer.music_player.songfile

import dev.musicplayer.music_player.tageditor.CoverPicture
import dev.musicplayer.music_player.tageditor.TagFileRules
import java.util.Locale

/** What of the changed sound matters to a song's tags. */
data class SoundChange(
    /** 1.25 plays a quarter faster. */
    val speed: Double,
    /** The song sounds higher or lower, also when only because of the speed. */
    val isPitchChanged: Boolean,
)

/** Which tags of a song its changed copy gets. Keys are named as TagLib gives them. */
object SongFileTagRules {
    const val TITLE = "TITLE"

    /**
     * About the old file or the old recording, so wrong for the new one. ENCODING is TagLib's name
     * for the encoder's name in an MP3 (TSSE) and an M4A (©too). TITLESORT would sort the new song
     * under its old title.
     */
    private val NEVER_COPIED = setOf(
        "R128TRACKGAIN", "R128ALBUMGAIN", "ITUNNORM", "ITUNSMPB",
        "ENCODER", "ENCODERSETTINGS", "ENCODING", "LENGTH",
        "MUSICBRAINZTRACKID", "MUSICBRAINZRELEASETRACKID", "ISRC", "TITLESORT",
    )
    private val NEVER_COPIED_BEGINNINGS = listOf("REPLAYGAIN", "ACOUSTID")
    private val TEMPO_KEYS = setOf("BPM", "TBPM")
    private val MUSICAL_KEY_KEYS = setOf("INITIALKEY", "KEY", "TKEY")

    /** An MP3 can hold iTunes' values as comments: `COMMENT:ITUNNORM`. */
    private const val COMMENT_PREFIX = "COMMENT:"
    private const val LYRICS = "LYRICS"

    /** How an M4A names free texts, when TagLib does not take it off: `----:com.apple.iTunes:NAME`. */
    private val MP4_FREE_TEXT_PREFIX = Regex("""^----:[^:]*:""")
    private val WORD_SEPARATORS = Regex("""[\s_-]""")

    /** What TagLib says of an M4A picture without a kind. */
    private const val UNNAMED_IMAGE_TYPE = "image/"

    /** The new song's texts: those of [source], changed for [change], with [title]. */
    fun textsFor(source: Map<String, List<String>>, title: String, change: SoundChange): Map<String, List<String>> {
        val texts = LinkedHashMap<String, List<String>>()
        for ((key, values) in source) {
            if (!isCopied(key, change)) continue
            texts[key] = if (isLyrics(key)) values.map { lyricsAtSpeed(it, change.speed) } else values
        }
        texts[TITLE] = listOf(title)
        return texts
    }

    private fun isCopied(key: String, change: SoundChange): Boolean {
        val name = plainName(key)
        return when {
            name == TITLE || name in NEVER_COPIED || NEVER_COPIED_BEGINNINGS.any(name::startsWith) -> false
            name in TEMPO_KEYS -> change.speed == 1.0
            name in MUSICAL_KEY_KEYS -> !change.isPitchChanged
            else -> true
        }
    }

    /** One spelling for "Acoustid Id" (M4A), "ACOUSTID_ID" (the others) and any capitals. */
    private fun plainName(key: String): String =
        key.replace(MP4_FREE_TEXT_PREFIX, "").uppercase(Locale.ROOT).removePrefix(COMMENT_PREFIX).replace(WORD_SEPARATORS, "")

    /** LYRICS, `LYRICS:<description>` of an MP3, UNSYNCEDLYRICS and SYNCEDLYRICS. */
    private fun isLyrics(key: String): Boolean =
        key.replace(MP4_FREE_TEXT_PREFIX, "").substringBefore(':').uppercase(Locale.ROOT).endsWith(LYRICS)

    /**
     * [pictures] with what an M4A does not say and other types need: the first is the front cover,
     * and the kind of image is told by its bytes. The bytes themselves are shared, not copied.
     */
    fun picturesFor(fileName: String, pictures: List<CoverPicture>): List<CoverPicture> =
        pictures.mapIndexed { index, picture ->
            val isCoverWithoutType = index == 0 && picture.pictureType.isEmpty() && !TagFileRules.isMp4(fileName)
            CoverPicture(
                data = picture.data,
                mimeType = if (picture.mimeType in setOf("", UNNAMED_IMAGE_TYPE)) imageTypeOf(picture) else picture.mimeType,
                pictureType = if (isCoverWithoutType) CoverPicture.FRONT_COVER else picture.pictureType,
                // TagLib's Android wrapper writes any other letter as two or three wrong ones.
                description = picture.description.takeIf { text -> text.all { it.code < ASCII_END } }.orEmpty(),
            )
        }

    private fun imageTypeOf(picture: CoverPicture): String = when {
        picture.data.startsWith(JPEG_START) -> "image/jpeg"
        picture.data.startsWith(PNG_START) -> "image/png"
        else -> picture.mimeType
    }

    private fun ByteArray.startsWith(start: ByteArray) = size >= start.size && start.indices.all { this[it] == start[it] }

    private const val ASCII_END = 128
    private val JPEG_START = byteArrayOf(0xFF.toByte(), 0xD8.toByte(), 0xFF.toByte())
    private val PNG_START = byteArrayOf(0x89.toByte(), 0x50, 0x4E, 0x47)
}
