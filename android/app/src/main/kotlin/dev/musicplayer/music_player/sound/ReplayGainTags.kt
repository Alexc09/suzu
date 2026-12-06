package dev.musicplayer.music_player.sound

import androidx.annotation.OptIn
import androidx.media3.common.Metadata
import androidx.media3.common.util.UnstableApi
import androidx.media3.extractor.metadata.id3.InternalFrame
import androidx.media3.extractor.metadata.id3.TextInformationFrame
import androidx.media3.extractor.metadata.vorbis.VorbisComment

/**
 * Reads the ReplayGain track gain from a song's tags: an ID3 TXXX frame (MP3), a Vorbis comment
 * (FLAC, Ogg, Opus) or an iTunes-style "----" atom (MP4/M4A), named REPLAYGAIN_TRACK_GAIN in any
 * letter case.
 */
@OptIn(UnstableApi::class)
object ReplayGainTags {
    const val TRACK_GAIN_NAME = "REPLAYGAIN_TRACK_GAIN"

    /** A number, optionally signed, with an optional "dB" after it: "-7.32 dB", "+1.5dB", "3". */
    private val gainPattern = Regex("""^\s*([+-]?\d+(?:\.\d+)?)\s*(?:dB)?\s*$""", RegexOption.IGNORE_CASE)

    /** The track gain in dB, or null when the tags have none (or an unreadable one). */
    fun trackGainDb(metadata: Metadata?): Double? {
        if (metadata == null) return null
        for (index in 0 until metadata.length()) {
            val text = trackGainText(metadata.get(index)) ?: continue
            parseGainDb(text)?.let { return it }
        }
        return null
    }

    /** "-7.32 dB" → −7.32; null for anything else. */
    fun parseGainDb(text: String): Double? =
        gainPattern.find(text)?.groupValues?.get(1)?.toDoubleOrNull()?.takeIf { it.isFinite() }

    private fun trackGainText(entry: Metadata.Entry): String? = when (entry) {
        is TextInformationFrame -> entry.values.firstOrNull().takeIf { entry.description.isTrackGain() }
        is VorbisComment -> entry.value.takeIf { entry.key.isTrackGain() }
        is InternalFrame -> entry.text.takeIf { entry.description.isTrackGain() }
        else -> null
    }

    private fun String?.isTrackGain(): Boolean = equals(TRACK_GAIN_NAME, ignoreCase = true)
}
