package dev.musicplayer.music_player.analysis.chords

/** The two ways to find a song's chords. */
enum class ChordModel { FAST, DETAILED }

/**
 * One chord. Pitch classes: 0 = C … 11 = B; a null [root] means no chord. [quality] is one of Tsumugi's
 * 62 names ("" = major, "m", "M7", "m7-5" …); both models use them.
 */
data class SongChord(val startMs: Long, val endMs: Long, val root: Int?, val quality: String, val bass: Int? = null)

/** A song's chords without gaps from 0 to its end, its beats, and its key (null = not known). */
data class SongChords(
    val chords: List<SongChord>,
    val beatsMs: List<Long>,
    val keyPitchClass: Int?,
    val isMinorKey: Boolean,
)

/** The beats in seconds, and the key as Essentia writes it ("Eb major"), null when it could not tell. */
class BeatsAndKey(val beats: DoubleArray, val key: String?)
