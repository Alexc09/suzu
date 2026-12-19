package dev.musicplayer.music_player.trim

/**
 * Which files the app can cut without changing their type. MP3, WAV, FLAC and Ogg (Vorbis or Opus)
 * are cut by the app's own code; M4A/MP4 with a single AAC audio track (and no video) through
 * Media3 Transformer, which copies the AAC frames without re-encoding. FLAC and Ogg files are
 * looked at first, as some can't be cut safely ([CheckingSongCutter]). WMA, ALAC and the rest are
 * not cut yet: the trim page says so.
 */
object TrimFileTypes {
    private val MP4_AUDIO = setOf("m4a", "mp4")

    fun extensionOf(fileName: String): String = fileName.substringAfterLast('.', "").lowercase()

    /**
     * Whether a file with [extension] can be cut. [isAacOnly] is asked only for MP4 files,
     * [isCuttable] only for types with a [CheckingSongCutter].
     */
    fun isSupported(
        extension: String,
        isAacOnly: () -> Boolean,
        isCuttable: (CheckingSongCutter) -> Boolean,
    ): Boolean = when {
        isMp4Audio(extension) -> isAacOnly()
        else -> when (val cutter = ownCutterFor(extension)) {
            null -> false
            is CheckingSongCutter -> isCuttable(cutter)
            else -> true
        }
    }

    fun isMp4Audio(extension: String): Boolean = extension in MP4_AUDIO

    /** The cutter for [extension]; [mp4] is used for M4A/MP4 files (checked to be AAC only). */
    fun cutterFor(extension: String, mp4: SongCutter): SongCutter? =
        if (isMp4Audio(extension)) mp4 else ownCutterFor(extension)

    private fun ownCutterFor(extension: String): SongCutter? = when (extension) {
        "mp3" -> Mp3Cutter()
        "wav" -> WavCutter()
        "flac" -> FlacCutter()
        "ogg", "oga", "opus" -> OggCutter()
        else -> null
    }
}
