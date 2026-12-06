package dev.musicplayer.music_player.analysis

/** The parts of a song's analysis the job can work out, each on its own. */
enum class SongPart(val mask: Int) {
    /** Style, vocals, moods, Sound, instruments and the embedding (EffNet and its heads). */
    TAGS(1),

    /** The sung language (Whisper), for songs the voice head calls sung. */
    LANGUAGE(2),

    /** BPM and key ([TempoKeyDetector]). */
    TEMPO_KEY(4),

    /** EBU R128 integrated loudness ([R128Loudness]), for loudness levelling during playback. */
    LOUDNESS(8),
    ;

    companion object {
        val ALL: Set<SongPart> = entries.toSet()

        fun fromMask(mask: Int): Set<SongPart> = entries.filter { mask and it.mask != 0 }.toSet()

        fun toMask(parts: Set<SongPart>): Int = parts.sumOf { it.mask }
    }
}

/**
 * Language, BPM, key and loudness of one song. A version is the detector's version when that part
 * was worked out (an empty language then means "not sung"), or 0 when it was not, failed or came
 * out empty (see [AnalysedSong.failedParts]).
 */
data class SongExtras(
    val languageVersion: Int = 0,
    val language: LanguageGuess? = null,
    val tempoKeyVersion: Int = 0,
    val tempoKey: TempoKey? = null,
    val loudnessVersion: Int = 0,
    /** Integrated loudness in LUFS; null when silent or not measurable. Never NaN. */
    val loudnessLufs: Double? = null,
)

/**
 * What the job made for one song: all tags ([tags] set), or only a fill-in of [extras].
 * [extrasMs] is the time language and BPM/key took added up (they may run at the same time),
 * [tempoKeyMs] the BPM/key part of it, [decodeMs] the decode (also for a fill-in), and
 * [loudnessMs] the loudness meter's own time while decoding (all for the log). [failedParts]: the
 * parts that failed or came out empty, with the reason; their version in [extras] is 0.
 */
class AnalysedSong(
    val tags: SongAnalysis?,
    val extras: SongExtras,
    val extrasMs: Long,
    val tempoKeyMs: Long = 0,
    val loudnessMs: Long = 0,
    val decodeMs: Long = 0,
    val failedParts: Map<SongPart, String> = emptyMap(),
)
