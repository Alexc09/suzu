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

/** Cuts one file type without changing the type. */
fun interface SongCutter {
    /**
     * Writes the kept part of [source] to [target] and returns the length the cut file should
     * decode to, in ms. Throws [TrimCutException] when the file can't be cut.
     */
    fun cut(source: File, target: File, range: TrimRange): Long
}

/** A cutter for a type that also has files it can't cut safely: it looks at the file first. */
interface CheckingSongCutter : SongCutter {
    /** Whether the file in [channel] is one [cut] can handle. Damage may show only in [cut]. */
    fun canCut(channel: FileChannel): Boolean
}
