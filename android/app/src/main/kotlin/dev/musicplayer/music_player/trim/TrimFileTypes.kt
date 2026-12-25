package dev.musicplayer.music_player.trim

import dev.musicplayer.music_player.songwrite.SongFormat

/**
 * Which files the app can cut without changing their type. MP3, WAV, FLAC and Ogg (Vorbis or Opus)
 * are cut by the app's own code; M4A/MP4 with a single AAC audio track (and no video) through
 * Media3 Transformer, which copies the AAC frames without re-encoding. FLAC and Ogg files are
 * looked at first, as some can't be cut safely ([CheckingSongCutter]). WMA, ALAC and the rest are
 * not cut yet: the trim page says so.
 */
object TrimFileTypes {
    fun extensionOf(fileName: String): String = SongFormat.extensionOf(fileName)

    /**
     * Whether a file with [extension] can be cut. [isAacOnly] is asked only for MP4 files,
     * [isCuttable] only for types with a [CheckingSongCutter].
     */
    fun isSupported(
        extension: String,
        isAacOnly: () -> Boolean,
        isCuttable: (CheckingSongCutter) -> Boolean,
    ): Boolean = when (val format = SongFormat.ofExtension(extension)) {
        null -> false
        SongFormat.M4A -> isAacOnly()
        else -> when (val cutter = ownCutterFor(format)) {
            null -> false
            is CheckingSongCutter -> isCuttable(cutter)
            else -> true
        }
    }

    /** The cutter for [extension]; [mp4] is used for M4A/MP4 files (checked to be AAC only). */
    fun cutterFor(extension: String, mp4: SongCutter): SongCutter? = when (val format = SongFormat.ofExtension(extension)) {
        null -> null
        SongFormat.M4A -> mp4
        else -> ownCutterFor(format)
    }

    private fun ownCutterFor(format: SongFormat): SongCutter? = when (format) {
        SongFormat.MP3 -> Mp3Cutter()
        SongFormat.WAV -> WavCutter()
        SongFormat.FLAC -> FlacCutter()
        SongFormat.OGG -> OggCutter()
        SongFormat.M4A -> null // Media3 cuts it, not the app's own code.
    }
}
