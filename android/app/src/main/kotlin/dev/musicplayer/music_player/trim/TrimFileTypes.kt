package dev.musicplayer.music_player.trim

/**
 * Which files the app can cut without changing their type. MP3 and WAV are cut by the app's own
 * code; M4A/MP4 with a single AAC audio track (and no video) through Media3 Transformer, which
 * copies the AAC frames without re-encoding. FLAC, Ogg, Opus, WMA, ALAC and the rest are not cut
 * yet: the trim page says so.
 */
object TrimFileTypes {
    private val OWN_CUTTERS = setOf("mp3", "wav")
    private val MP4_AUDIO = setOf("m4a", "mp4")

    fun extensionOf(fileName: String): String = fileName.substringAfterLast('.', "").lowercase()

    /** Whether [extension] can be cut; [isAacOnly] is asked only for MP4 files. */
    fun isSupported(extension: String, isAacOnly: () -> Boolean): Boolean = when (extension) {
        in OWN_CUTTERS -> true
        in MP4_AUDIO -> isAacOnly()
        else -> false
    }

    fun isMp4Audio(extension: String): Boolean = extension in MP4_AUDIO

    /** The cutter for [extension]; [mp4] is used for M4A/MP4 files (checked to be AAC only). */
    fun cutterFor(extension: String, mp4: SongCutter): SongCutter? = when (extension) {
        "mp3" -> Mp3Cutter()
        "wav" -> WavCutter()
        in MP4_AUDIO -> mp4
        else -> null
    }
}
