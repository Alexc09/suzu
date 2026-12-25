package dev.musicplayer.music_player.lyrics

import androidx.media3.common.Metadata
import androidx.media3.extractor.metadata.id3.BinaryFrame
import androidx.media3.extractor.metadata.id3.TextInformationFrame
import androidx.media3.extractor.metadata.vorbis.VorbisComment

/** The lyrics inside a song's tags; each part is null when the tags have none. */
data class EmbeddedLyrics(val text: String?, val timedLines: List<TimedLyric>?) {
    companion object {
        val NONE = EmbeddedLyrics(text = null, timedLines = null)

        /**
         * Picks the lyrics out of the tag entries Media3 read from a file. The first non-empty
         * entry of each kind wins (a file can hold lyrics in several languages). An entry over
         * [LyricsText.MAX_LYRICS_BYTES] counts as empty.
         * - ID3 (MP3, also ID3 tags on other files): USLT and SYLT frames, which Media3 leaves
         *   undecoded; a `TXXX` frame named LYRICS or UNSYNCEDLYRICS.
         * - MP4/M4A: Media3 turns the `©lyr` atom into a text frame with the id USLT.
         * - FLAC, Ogg Vorbis, Opus: the LYRICS or UNSYNCEDLYRICS comment.
         */
        fun fromTagEntries(entries: List<Metadata.Entry>): EmbeddedLyrics {
            val text = entries.firstNotNullOfOrNull(::unsyncedTextOf)
            val timedLines = entries.firstNotNullOfOrNull { entry ->
                (entry as? BinaryFrame)
                    ?.takeIf { it.id in Id3LyricsFrames.SYNCED_FRAME_IDS && it.isLyricsSize() }
                    ?.let { Id3LyricsFrames.parseSynced(it.data) }
            }
            return EmbeddedLyrics(text, timedLines)
        }

        /** Tag names of unsynced lyrics in Vorbis comments and ID3 `TXXX` frames (any case). */
        private val LYRICS_FIELD_NAMES = setOf("LYRICS", "UNSYNCEDLYRICS")

        private const val ID3_USER_TEXT_FRAME_ID = "TXXX"

        private fun unsyncedTextOf(entry: Metadata.Entry): String? {
            val text = when (entry) {
                is BinaryFrame ->
                    if (entry.id in Id3LyricsFrames.UNSYNCED_FRAME_IDS && entry.isLyricsSize()) {
                        Id3LyricsFrames.parseUnsynced(entry.data)
                    } else {
                        null
                    }
                is TextInformationFrame -> when {
                    entry.id in Id3LyricsFrames.UNSYNCED_FRAME_IDS -> entry.value
                    entry.id == ID3_USER_TEXT_FRAME_ID && entry.description.isLyricsFieldName() -> entry.value
                    else -> null
                }
                is VorbisComment -> if (entry.key.isLyricsFieldName()) entry.value else null
                else -> null
            }
            return text?.takeIf { it.length <= LyricsText.MAX_LYRICS_BYTES && it.isNotBlank() }
        }

        private fun BinaryFrame.isLyricsSize(): Boolean = data.size <= LyricsText.MAX_LYRICS_BYTES

        private fun String?.isLyricsFieldName(): Boolean =
            this != null && uppercase() in LYRICS_FIELD_NAMES
    }
}
