package dev.musicplayer.music_player.trim

import java.io.File
import java.nio.channels.FileChannel

/** The part of a song to keep. [endMs] null keeps the song to its end (the end handle was not moved). */
data class TrimRange(val startMs: Long, val endMs: Long?) {
    companion object {
        /** The shortest song the trim page lets the user keep (user decision 2026-12-06). */
        const val MIN_KEPT_MS = 1000L
    }
}

/**
 * What a cutter wrote. [durationMs] is the length the cut file should decode to. [precisionMs] is
 * how far that may be from the asked range, as a cut lands on whole frames of the format.
 * [songMs] is how long the whole song plays by its frames, where the cutter counts them: a decoder
 * can stop before the end when the song is damaged or its header is wrong. Null when it is not known.
 */
data class CutLength(val durationMs: Long, val precisionMs: Long, val songMs: Long? = null)

/** Cuts one file type without changing the type. */
fun interface SongCutter {
    /**
     * Writes the kept part of [source] to [target] and returns its length. Throws
     * [TrimCutException] when the file can't be cut.
     */
    fun cut(source: File, target: File, range: TrimRange): CutLength

    /**
     * As the other [cut]. [songMs] gives the song's decoded length (null: it can't be decoded), for a
     * cutter that may find no length in the file.
     */
    fun cut(source: File, target: File, range: TrimRange, songMs: () -> Long?): CutLength = cut(source, target, range)
}

/** A cutter for a type that also has files it can't cut safely: it looks at the file first. */
interface CheckingSongCutter : SongCutter {
    /** Whether the file in [channel] is one [cut] can handle. Damage may show only in [cut]. */
    fun canCut(channel: FileChannel): Boolean
}
